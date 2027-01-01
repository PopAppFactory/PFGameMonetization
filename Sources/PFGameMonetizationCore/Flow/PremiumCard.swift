// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// What a touch on a card asks for.
public enum PremiumCardAction: Hashable, Sendable {
  /// The close icon, or a touch outside the card.
  case close
  /// The start card: a plan, through the parents' gate.
  case choose(PremiumPlan)
  /// The ended card: on to the Premium card, through the gate.
  case getPremium
  /// The Premium card, past the gate: buy a plan.
  case buy(PremiumPlan)
  case privacy
  case terms
  case restore
  /// The pending and offline cards' button.
  case ok
}

/// The privacy policy and the terms. A link without its URL is left off the cards.
public struct PremiumLinks: Equatable, Sendable {
  public var privacy: URL?
  public var terms: URL?

  public init(privacy: URL?, terms: URL?) {
    self.privacy = privacy
    self.terms = terms
  }

  public init(configuration: PremiumConfiguration) {
    self.init(privacy: configuration.privacyURL, terms: configuration.termsURL)
  }
}

/// What a card says: whether it shows the app's art, its title, one paragraph, its buttons, each
/// with an optional line of terms under it, how they stand, its links, and whether it closes.
public struct PremiumCard: Equatable, Sendable {

  public enum Kind: String, CaseIterable, Sendable {
    /// The offering: the two plans, each with its terms. Monthly has the free week.
    case start
    /// Premium access is no longer active.
    case ended
    /// The two plans, past the gate.
    case premium
    /// A purchase waits on someone else.
    case pending
    /// The download's record cannot be read for want of a network.
    case offline
  }

  /// How the buttons stand.
  public enum Arrangement: Equatable, Sendable {
    /// Side by side, as wide as one another, at every size.
    case row
    /// One under the other where the card is tall, side by side where it is short.
    case column
    /// One button, as wide as its label.
    case single
  }

  public struct Button: Equatable, Sendable {
    public var action: PremiumCardAction
    public var title: String
    /// A line under the button: the plan's terms.
    public var terms: String?

    public init(action: PremiumCardAction, title: String, terms: String? = nil) {
      self.action = action
      self.title = title
      self.terms = terms
    }
  }

  public struct Link: Equatable, Sendable {
    public var action: PremiumCardAction
    public var title: String

    public init(action: PremiumCardAction, title: String) {
      self.action = action
      self.title = title
    }
  }

  public var kind: Kind
  /// Whether the skin's art stands over the title.
  public var showsArt: Bool
  public var title: String
  public var text: String
  public var buttons: [Button]
  public var arrangement: Arrangement
  public var links: [Link]
  public var closable: Bool
  /// What VoiceOver says for the close icon.
  public var closeLabel: String

  public init(
    kind: Kind,
    showsArt: Bool,
    title: String,
    text: String,
    buttons: [Button],
    arrangement: Arrangement,
    links: [Link] = [],
    closable: Bool = true,
    closeLabel: String = "Close"
  ) {
    self.kind = kind
    self.showsArt = showsArt
    self.title = title
    self.text = text
    self.buttons = buttons
    self.arrangement = arrangement
    self.links = links
    self.closable = closable
    self.closeLabel = closeLabel
  }
}

public extension PremiumCard {

  /// What a price shows while the store has not given it.
  static let pendingPrice = "…"

  /// The card of `kind`, in the app's language.
  static func make(_ kind: Kind, texts: PremiumTexts, prices: PremiumPrices?, links: PremiumLinks) -> PremiumCard {
    let monthly = prices?.monthly ?? pendingPrice
    let lifetime = prices?.lifetime ?? pendingPrice
    var legal: [Link] = []
    if links.privacy != nil { legal.append(Link(action: .privacy, title: texts.text(.privacy))) }
    if links.terms != nil { legal.append(Link(action: .terms, title: texts.text(.terms))) }
    legal.append(Link(action: .restore, title: texts.text(.restore)))
    let closeLabel = texts.text(.close)

    switch kind {
    case .start:
      // The start title offers the free week, so an account that has had it reads the Premium card's.
      let hadFreeWeek = prices?.monthlyOfferOpen == false
      let monthlyTerms: PremiumText = hadFreeWeek ? .startMonthlyTermsNoOffer : .startMonthlyTerms
      return PremiumCard(
        kind: .start, showsArt: true,
        title: texts.text(hadFreeWeek ? .premiumTitle : .startTitle),
        text: texts.text(hadFreeWeek ? .premiumText : .startText),
        buttons: [
          Button(action: .choose(.monthly), title: texts.text(.startMonthly(price: monthly)), terms: texts.text(monthlyTerms)),
          Button(action: .choose(.lifetime), title: texts.text(.startLifetime(price: lifetime)), terms: texts.text(.startLifetimeTerms)),
        ],
        arrangement: .row, links: legal, closeLabel: closeLabel)
    case .ended:
      return PremiumCard(
        kind: .ended, showsArt: true,
        title: texts.text(.endedTitle), text: texts.text(.endedText),
        buttons: [Button(action: .getPremium, title: texts.text(.endedButton(price: monthly)))],
        arrangement: .single, closeLabel: closeLabel)
    case .premium:
      // It comes after a subscription has ended, and the App Store gives the free week once.
      let buttons = texts.premiumHasTerms
        ? [
          Button(action: .buy(.monthly), title: texts.text(.startMonthly(price: monthly)), terms: texts.text(.startMonthlyTermsNoOffer)),
          Button(action: .buy(.lifetime), title: texts.text(.startLifetime(price: lifetime)), terms: texts.text(.startLifetimeTerms)),
        ]
        : [
          Button(action: .buy(.monthly), title: texts.text(.premiumMonthly(price: monthly))),
          Button(action: .buy(.lifetime), title: texts.text(.premiumLifetime(price: lifetime))),
        ]
      return PremiumCard(
        kind: .premium, showsArt: true,
        title: texts.text(.premiumTitle), text: texts.text(.premiumText),
        buttons: buttons, arrangement: .column, links: legal, closeLabel: closeLabel)
    case .pending:
      return PremiumCard(
        kind: .pending, showsArt: false,
        title: texts.text(.pendingTitle), text: texts.text(.pendingText),
        buttons: [Button(action: .ok, title: texts.text(.ok))],
        arrangement: .single, closeLabel: closeLabel)
    case .offline:
      return PremiumCard(
        kind: .offline, showsArt: false,
        title: texts.text(.offlineTitle), text: texts.text(.offlineText),
        buttons: [Button(action: .ok, title: texts.text(.ok))],
        arrangement: .single, closeLabel: closeLabel)
    }
  }
}
