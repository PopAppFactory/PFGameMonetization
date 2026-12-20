// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineRIBs
import Foundation
import ModaalAppServices
import ModaalSupport
import UIKit

/// What the flow tells its parent.
public protocol PremiumFlowListener: AnyObject {
  /// The flow's last card has slid away: detach the flow.
  func premiumFlowDidClose()
}

/// What the flow's interactor drives: the card kit's `PremiumFlowNode`, or an app's own nodes.
public protocol PremiumFlowPresentable: Presentable {
  /// A button, a link or the close icon of the card that is up.
  var actionHandler: AnyActionHandler<PremiumCardAction>? { get set }
  /// The card slides up, in place of any card that is up.
  func show(_ card: PremiumCard)
  /// The card that is up takes new texts in place, and keeps its busy state.
  func update(_ card: PremiumCard)
  /// The card that is up slides down, then `completion`; at once if none is up.
  func hideCard(completion: @escaping () -> Void)
  /// The card's controls wait, dimmed, or come back.
  func setBusy(_ busy: Bool)
}

/// Runs `PremiumFlowMachine`: it feeds the machine the card's actions, the gate's answers, the
/// purchases' outcomes and the access, and runs the effects it returns, in order.
final class PremiumFlowInteractor: PresentableInteractor<PremiumFlowPresentable>, PremiumFlowInteractable {

  weak var router: PremiumFlowRouting?
  weak var listener: PremiumFlowListener?

  init(
    presenter: PremiumFlowPresentable,
    machine: PremiumFlowMachine,
    access: PremiumAccessing,
    policy: PremiumPromptPolicy,
    skin: PremiumSkin,
    clock: PremiumClock,
    urlOpener: URLOpening,
    windowScene: @escaping () -> UIWindowScene?
  ) {
    self.machine = machine
    self.access = access
    self.policy = policy
    self.skin = skin
    self.clock = clock
    self.urlOpener = urlOpener
    self.windowScene = windowScene
    super.init(presenter: presenter)
    presenter.actionHandler = AnyActionHandler(self) { interactor, action in
      interactor.send(.action(action))
    }
  }

  override func didBecomeActive() {
    super.didBecomeActive()
    skin.prepare()
    send(.started)
    // Changes only: a flow opened while play is open, as Manage subscription is, stays up.
    access.access
      .dropFirst()
      .sink { [weak self] in self?.send(.accessChanged($0)) }
      .cancelOnDeactivate(interactor: self)
    access.prices
      .dropFirst()
      .sink { [weak self] in self?.send(.pricesChanged($0)) }
      .cancelOnDeactivate(interactor: self)
  }

  override func willResignActive() {
    super.willResignActive()
    closeTimer = nil
    purchase = nil
    restore = nil
    queue = []
    skin.release()
  }

  // MARK: - PremiumGateListener

  func premiumGateDidPass() {
    send(.gatePassed)
  }

  func premiumGateDidFail() {
    send(.gateFailed)
  }

  func premiumGateDidClose() {
    send(.gateClosed)
  }

  // MARK: - Private

  private var machine: PremiumFlowMachine
  private let access: PremiumAccessing
  private let policy: PremiumPromptPolicy
  private let skin: PremiumSkin
  private let clock: PremiumClock
  private let urlOpener: URLOpening
  private let windowScene: () -> UIWindowScene?
  private var queue: [PremiumFlowEffect] = []
  private var draining = false
  private var waitingForHide = false
  private var closeTimer: AnyCancellable?
  private var purchase: AnyCancellable?
  private var restore: AnyCancellable?

  private func send(_ event: PremiumFlowEvent) {
    guard isActive else { return }
    queue += machine.handle(event)
    drain()
  }

  /// Runs the effects in order. A card's slide down holds the rest until it ends.
  private func drain() {
    guard !draining else { return }
    draining = true
    defer { draining = false }
    while !waitingForHide, isActive, !queue.isEmpty {
      let effect = queue.removeFirst()
      guard effect == .hideCard else {
        run(effect)
        continue
      }
      waitingForHide = true
      presenter.hideCard { [weak self] in
        guard let self else { return }
        self.waitingForHide = false
        self.drain()
      }
    }
  }

  private func run(_ effect: PremiumFlowEffect) {
    switch effect {
    case let .showCard(card):
      presenter.show(card)
    case let .updateCard(card):
      presenter.update(card)
    case .hideCard:
      presenter.hideCard {}
    case let .setBusy(busy):
      presenter.setBusy(busy)
    case .attachGate:
      router?.routeToGate()
    case .detachGate:
      router?.dismissGate()
    case let .purchase(plan):
      purchase = access.purchase(plan)
        .first()
        .sink { [weak self] in self?.send(.purchaseEnded($0)) }
    case .startTrial:
      access.startTrial()
    case .restore:
      restore = access.restore()
        .first()
        .sink { [weak self] in self?.send(.restoreEnded) }
    case .revalidate:
      access.revalidate()
    case let .openURL(url):
      urlOpener.open(url)
    case .manageSubscriptions:
      if let scene = windowScene() {
        access.manageSubscriptions(in: scene)
      }
    case .playButtonSound:
      skin.playButtonSound()
    case .recordStartCardClosed:
      policy.startCardClosed()
    case .closeAfterDelay:
      closeTimer = clock.schedule(after: PremiumFlowMachine.closeDelay) { [weak self] in
        self?.send(.closeDelayEnded)
      }
    case .close:
      presenter.hideCard { [weak self] in
        self?.listener?.premiumFlowDidClose()
      }
    }
  }
}
