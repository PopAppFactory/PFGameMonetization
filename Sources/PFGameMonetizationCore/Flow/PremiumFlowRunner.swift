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

  /// How long after a card comes up a purchase or a restore starts: the card stands by then. The App
  /// Store's sheet makes the app inactive, which stops a card where it is, halfway up the screen.
  public static let cardArrival: TimeInterval = 0.6

  /// How long after the gate comes up `-PilotGate` answers it: it stands by then.
  public static let pilotGateDelay: TimeInterval = 1

  public weak var output: PremiumFlowOutput?

  /// - Parameters:
  ///   - machine: The flow's rules, on the entry it opens on.
  ///   - access: Buys, restores, and gives the access and the prices.
  ///   - policy: This launch's policy; the runner tells it when the start card closes.
  ///   - clock: Schedules the close after a purchase.
  ///   - arguments: A DEBUG build reads `-PilotGate` in them.
  public init(
    machine: PremiumFlowMachine, access: PremiumAccessing, policy: PremiumPromptPolicy, clock: PremiumClock,
    arguments: [String] = ProcessInfo.processInfo.arguments
  ) {
    self.machine = machine
    self.access = access
    self.policy = policy
    self.clock = clock
    var pilotAnswer: PremiumFlowEvent?
    #if DEBUG
    switch PremiumPilot(arguments: arguments).gateAnswer {
    case .pass: pilotAnswer = .gatePassed
    case .fail: pilotAnswer = .gateFailed
    case nil: break
    }
    #endif
    self.pilotAnswer = pilotAnswer
  }

  /// Opens the flow on its entry, and follows the access and the prices.
  public func start() {
    guard !isRunning else { return }
    isRunning = true
    isStarting = true
    send(.started)
    isStarting = false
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
    gateTimer = nil
    arrivalTimer = nil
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
  /// `-PilotGate`'s answer to each gate; `nil` leaves the gate to the player.
  private let pilotAnswer: PremiumFlowEvent?
  private var isRunning = false
  private var isStarting = false
  private var subscriptions = Set<AnyCancellable>()
  private var queue: [PremiumFlowEffect] = []
  private var draining = false
  private var waitingForHide = false
  private var closeTimer: AnyCancellable?
  private var gateTimer: AnyCancellable?
  /// Runs while a card is on its way up.
  private var arrivalTimer: AnyCancellable?
  private var purchase: AnyCancellable?
  private var restore: AnyCancellable?

  /// Runs the effects in order. A card on its way out holds the rest until it has left, and a card on
  /// its way up holds what opens the App Store's sheet until it stands.
  private func drain() {
    guard !draining else { return }
    draining = true
    defer { draining = false }
    while !waitingForHide, isRunning, let effect = queue.first {
      if effect.opensAppStoreSheet, arrivalTimer != nil { return }
      queue.removeFirst()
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
      arrivalTimer = clock.schedule(after: Self.cardArrival) { [weak self] in
        self?.arrivalTimer = nil
        self?.drain()
      }
    case let .updateCard(card):
      output?.updateCard(card)
    case .hideCard:
      break
    case let .setBusy(busy):
      output?.setBusy(busy)
    case .attachGate:
      output?.showGate()
      if let pilotAnswer {
        gateTimer = clock.schedule(after: Self.pilotGateDelay) { [weak self] in self?.send(pilotAnswer) }
      }
    case .detachGate:
      gateTimer = nil
      output?.hideGate()
    case let .purchase(plan):
      purchase = access.purchase(plan)
        .first()
        .sink { [weak self] in self?.send(.purchaseEnded($0)) }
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
      // Manage subscription without a gate closes as it starts. Its parent may still be attaching the
      // flow, and could not take it down yet.
      guard !isStarting else {
        closeTimer = clock.schedule(after: 0) { [weak self] in self?.run(.close) }
        return
      }
      output?.hideCard { [weak self] in
        self?.output?.flowDidClose()
      }
    }
  }
}

private extension PremiumFlowEffect {
  /// Whether the App Store's sheet can come up over the card.
  var opensAppStoreSheet: Bool {
    switch self {
    case .purchase, .restore: true
    default: false
    }
  }
}
