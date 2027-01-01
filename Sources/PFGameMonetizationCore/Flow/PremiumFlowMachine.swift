// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// What happens to a flow.
public enum PremiumFlowEvent: Equatable, Sendable {
  /// The flow is up: open its entry.
  case started
  case action(PremiumCardAction)
  case gatePassed
  case gateFailed
  case gateClosed
  case purchaseEnded(PurchaseOutcome)
  case restoreEnded
  /// The access changed after the flow opened.
  case accessChanged(PremiumAccess)
  case pricesChanged(PremiumPrices?)
  /// `PremiumFlowMachine.closeDelay` has passed since `.closeAfterDelay`.
  case closeDelayEnded
}

/// What the flow's interactor does, in order.
public enum PremiumFlowEffect: Equatable, Sendable {
  /// The card slides up, in place of any card that is up.
  case showCard(PremiumCard)
  /// The card that is up takes new texts, such as the prices, in place.
  case updateCard(PremiumCard)
  /// The card that is up slides down. The next effect waits for it.
  case hideCard
  /// The card's controls wait, dimmed, or come back.
  case setBusy(Bool)
  case attachGate
  case detachGate
  case purchase(PremiumPlan)
  case restore
  case revalidate
  case openURL(URL)
  case manageSubscriptions
  case playButtonSound
  case recordStartCardClosed
  /// Send `.closeDelayEnded` after `PremiumFlowMachine.closeDelay`.
  case closeAfterDelay
  /// The card slides down, and the flow tells its listener it has closed.
  case close
}

/// The flow's rules, as a value: which card shows, what goes through the parents' gate, and when
/// the flow closes.
///
/// - The start card's two buttons and three links, the ended card's Get Premium, and Manage
///   subscription go through the gate. A failed or closed gate brings the card back and buys
///   nothing. The Premium card is past the gate. In an app without a gate each goes straight on, and
///   the card stays up.
/// - Monthly and lifetime ask the store for the purchase, on the start card as on the Premium card.
///   Monthly's introductory offer is the free week; lifetime is paid at once.
/// - A purchase that lands, or any change of access to playable, closes the flow 0.5 s later. A
///   cancelled or failed purchase leaves the card as it was; a pending one shows the pending card.
///   The controls are busy while a purchase or a restore runs.
/// - The offline card's OK revalidates and closes.
public struct PremiumFlowMachine {

  /// The pause between play opening and the card leaving.
  public static let closeDelay: TimeInterval = 0.5

  /// - Parameter hasGate: Whether a parents' gate stands before the prices and the links. An app that
  ///   is not for children can pass `false`.
  public init(
    entry: PremiumFlowEntry, texts: PremiumTexts, links: PremiumLinks, prices: PremiumPrices?, hasGate: Bool = true
  ) {
    self.entry = entry
    self.texts = texts
    self.links = links
    self.prices = prices
    self.hasGate = hasGate
  }

  public mutating func handle(_ event: PremiumFlowEvent) -> [PremiumFlowEffect] {
    guard !closing else { return [] }
    switch event {
    case .started:
      return start()
    case let .action(action):
      return tap(action)
    case .gatePassed:
      return gatePassed()
    case .gateFailed, .gateClosed:
      return gateReturned()
    case let .purchaseEnded(outcome):
      return purchaseEnded(outcome)
    case .restoreEnded:
      busy = false
      return cardUp ? [.setBusy(false)] : []
    case let .accessChanged(access):
      return access.isPlayable ? closeSoon() : []
    case let .pricesChanged(prices):
      self.prices = prices
      guard cardUp, let shown, [.start, .ended, .premium].contains(shown) else { return [] }
      return [.updateCard(card(shown))]
    case .closeDelayEnded:
      return close()
    }
  }

  // MARK: - Private

  private enum Gated: Equatable {
    case action(PremiumCardAction)
    case manageSubscription
  }

  private let entry: PremiumFlowEntry
  private let texts: PremiumTexts
  private let links: PremiumLinks
  private var prices: PremiumPrices?
  private let hasGate: Bool
  /// The card that is up, or was before the gate.
  private var shown: PremiumCard.Kind?
  private var cardUp = false
  private var gateUp = false
  private var gated: Gated?
  private var busy = false
  private var startShown = false
  private var closeScheduled = false
  private var closing = false

  private mutating func start() -> [PremiumFlowEffect] {
    switch entry {
    case .start: show(.start)
    case .ended: show(.ended)
    case .offline: show(.offline)
    case .premium: show(.premium)
    case .pending: show(.pending)
    case .manageSubscription: throughGate(.manageSubscription)
    }
  }

  private mutating func tap(_ action: PremiumCardAction) -> [PremiumFlowEffect] {
    guard cardUp, !busy, let shown else { return [] }
    var effects: [PremiumFlowEffect] = [.playButtonSound]
    switch (shown, action) {
    case (_, .close):
      effects += close()
    case (.offline, .ok):
      effects += [.revalidate] + close()
    case (_, .ok):
      effects += close()
    case (.start, _), (.ended, _):
      effects += throughGate(.action(action))
    default:
      effects += pass(action)
    }
    return effects
  }

  private mutating func throughGate(_ gated: Gated) -> [PremiumFlowEffect] {
    guard hasGate else { return past(gated) }
    self.gated = gated
    gateUp = true
    let hide: [PremiumFlowEffect] = cardUp ? [.hideCard] : []
    cardUp = false
    return hide + [.attachGate]
  }

  private mutating func gatePassed() -> [PremiumFlowEffect] {
    guard gateUp else { return [] }
    gateUp = false
    let gated = gated
    self.gated = nil
    return [.detachGate] + (gated.map { past($0) } ?? [])
  }

  private mutating func past(_ gated: Gated) -> [PremiumFlowEffect] {
    switch gated {
    case let .action(action): return pass(action)
    case .manageSubscription: return [.manageSubscriptions] + close()
    }
  }

  private mutating func gateReturned() -> [PremiumFlowEffect] {
    guard gateUp else { return [] }
    gateUp = false
    gated = nil
    guard let shown else { return [.detachGate] + close() }
    return [.detachGate] + show(shown)
  }

  /// What a button or a link does, past the gate.
  private mutating func pass(_ action: PremiumCardAction) -> [PremiumFlowEffect] {
    switch action {
    case let .choose(plan), let .buy(plan):
      return buy(plan)
    case .getPremium:
      return show(.premium)
    case .privacy:
      return (links.privacy.map { [.openURL($0)] } ?? []) + reshow()
    case .terms:
      return (links.terms.map { [.openURL($0)] } ?? []) + reshow()
    case .restore:
      busy = true
      return reshow(busy: true) + [.restore]
    case .close, .ok:
      return close()
    }
  }

  private mutating func buy(_ plan: PremiumPlan) -> [PremiumFlowEffect] {
    busy = true
    return reshow(busy: true) + [.purchase(plan)]
  }

  private mutating func purchaseEnded(_ outcome: PurchaseOutcome) -> [PremiumFlowEffect] {
    switch outcome {
    case .purchased:
      return closeSoon()
    case .pending:
      busy = false
      return show(.pending)
    case .cancelled, .failed:
      busy = false
      return cardUp ? [.setBusy(false)] : []
    }
  }

  /// The card the gate was raised from comes back; a card that is up stays.
  private mutating func reshow(busy: Bool = false) -> [PremiumFlowEffect] {
    if cardUp { return busy ? [.setBusy(true)] : [] }
    guard let shown else { return [] }
    return show(shown, busy: busy)
  }

  private mutating func show(_ kind: PremiumCard.Kind, busy: Bool = false) -> [PremiumFlowEffect] {
    shown = kind
    cardUp = true
    if kind == .start { startShown = true }
    return [.showCard(card(kind))] + (busy ? [.setBusy(true)] : [])
  }

  private mutating func closeSoon() -> [PremiumFlowEffect] {
    guard !closeScheduled else { return [] }
    closeScheduled = true
    busy = true
    return [.closeAfterDelay]
  }

  private mutating func close() -> [PremiumFlowEffect] {
    closing = true
    var effects: [PremiumFlowEffect] = []
    if gateUp {
      gateUp = false
      effects.append(.detachGate)
    }
    if startShown { effects.append(.recordStartCardClosed) }
    effects.append(.close)
    return effects
  }

  private func card(_ kind: PremiumCard.Kind) -> PremiumCard {
    PremiumCard.make(kind, texts: texts, prices: prices, links: links)
  }
}
