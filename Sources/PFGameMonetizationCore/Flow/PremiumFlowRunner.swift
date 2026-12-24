// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation
import UIKit

/// What a `PremiumFlowRunner` drives: the app's cards, its parents' gate, and the few things the
/// flow asks the app to do. The runner calls it on the main thread.
public protocol PremiumFlowOutput: AnyObject {
  /// The card comes up, in place of any card that is up.
  func showCard(_ card: PremiumCard)
  /// The card that is up takes new texts in place, and keeps its busy state.
  func updateCard(_ card: PremiumCard)
  /// The card that is up leaves, then `completion`; at once if none is up.
  func hideCard(completion: @escaping () -> Void)
  /// The card's controls wait, dimmed, or come back.
  func setBusy(_ busy: Bool)
  /// The parents' gate comes up. Its answer goes to the runner: `.gatePassed`, `.gateFailed` or
  /// `.gateClosed`.
  func showGate()
  /// The gate leaves, if it is up.
  func hideGate()
  func playButtonSound()
  func openURL(_ url: URL)
  /// The scene Manage subscription opens in; `nil` opens nothing.
  var windowScene: UIWindowScene? { get }
  /// The flow's last card has left: take the flow down.
  func flowDidClose()
}

/// Runs `PremiumFlowMachine`: it feeds the machine the card's actions, the gate's answers, the
/// purchases' outcomes and the access, and runs the effects it returns, in order, on its output.
///
/// `PremiumFlowBuilder` does this for an app on CombineRIBs and SpriteKit. An app with its own UI
/// keeps a runner for as long as the flow is up, sets `output`, and calls `start()`.
public final class PremiumFlowRunner {

  public weak var output: PremiumFlowOutput?

  /// - Parameters:
  ///   - machine: The flow's rules, on the entry it opens on.
  ///   - access: Buys, restores, starts the free week, and gives the access and the prices.
  ///   - policy: This launch's policy; the runner tells it when the start card closes.
  ///   - clock: Schedules the close after a purchase.
  public init(machine: PremiumFlowMachine, access: PremiumAccessing, policy: PremiumPromptPolicy, clock: PremiumClock) {
    self.machine = machine
    self.access = access
    self.policy = policy
    self.clock = clock
  }

  /// Opens the flow on its entry, and follows the access and the prices.
  public func start() {
    guard !isRunning else { return }
    isRunning = true
    send(.started)
    // Changes only: a flow opened while play is open, as Manage subscription is, stays up.
    access.access
      .dropFirst()
      .sink { [weak self] in self?.send(.accessChanged($0)) }
      .store(in: &subscriptions)
    access.prices
      .dropFirst()
      .sink { [weak self] in self?.send(.pricesChanged($0)) }
      .store(in: &subscriptions)
  }

  /// Drops what is under way and tells the output nothing more: the flow is going.
  public func stop() {
    isRunning = false
    subscriptions.removeAll()
    closeTimer = nil
    purchase = nil
    restore = nil
    queue = []
  }

  /// The card's actions and the gate's answers. The runner sends the machine its other events.
  public func send(_ event: PremiumFlowEvent) {
    guard isRunning else { return }
    queue += machine.handle(event)
    drain()
  }

  // MARK: - Private

  private var machine: PremiumFlowMachine
  private let access: PremiumAccessing
  private let policy: PremiumPromptPolicy
  private let clock: PremiumClock
  private var isRunning = false
  private var subscriptions = Set<AnyCancellable>()
  private var queue: [PremiumFlowEffect] = []
  private var draining = false
  private var waitingForHide = false
  private var closeTimer: AnyCancellable?
  private var purchase: AnyCancellable?
  private var restore: AnyCancellable?

  /// Runs the effects in order. A card on its way out holds the rest until it has left.
  private func drain() {
    guard !draining else { return }
    draining = true
    defer { draining = false }
    while !waitingForHide, isRunning, !queue.isEmpty {
      let effect = queue.removeFirst()
      guard effect == .hideCard, let output else {
        run(effect)
        continue
      }
      waitingForHide = true
      output.hideCard { [weak self] in
        guard let self else { return }
        self.waitingForHide = false
        self.drain()
      }
    }
  }

  private func run(_ effect: PremiumFlowEffect) {
    switch effect {
    case let .showCard(card):
      output?.showCard(card)
    case let .updateCard(card):
      output?.updateCard(card)
    case .hideCard:
      break
    case let .setBusy(busy):
      output?.setBusy(busy)
    case .attachGate:
      output?.showGate()
    case .detachGate:
      output?.hideGate()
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
      output?.openURL(url)
    case .manageSubscriptions:
      if let scene = output?.windowScene {
        access.manageSubscriptions(in: scene)
      }
    case .playButtonSound:
      output?.playButtonSound()
    case .recordStartCardClosed:
      policy.startCardClosed()
    case .closeAfterDelay:
      closeTimer = clock.schedule(after: PremiumFlowMachine.closeDelay) { [weak self] in
        self?.send(.closeDelayEnded)
      }
    case .close:
      output?.hideCard { [weak self] in
        self?.output?.flowDidClose()
      }
    }
  }
}
