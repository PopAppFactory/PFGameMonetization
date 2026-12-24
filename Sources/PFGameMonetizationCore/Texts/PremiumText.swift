// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// The four texts each app words for itself, in its own languages.
public enum PremiumAppText: String, CaseIterable, Sendable {
  /// The start card's title, such as "Try Monetization Playground Premium free for 7 days", while
  /// the monthly free week is open to the account.
  case startTitle
  /// The start card's paragraph, under that title.
  case startText
  /// The Premium card's title, and the start card's once the account has had the free week.
  case premiumTitle
  /// The paragraph under that title.
  case premiumText
}

/// The 20 generic texts the package ships in 22 languages, in `Premium.xcstrings`. A case that
/// holds a price carries it, as the store formats it.
public enum PremiumText: Hashable, Sendable {
  case startMonthly(price: String)
  case startMonthlyTerms
  case startMonthlyTermsNoOffer
  case startLifetime(price: String)
  case startLifetimeTerms
  case endedTitle
  case endedText
  case endedButton(price: String)
  case premiumMonthly(price: String)
  case premiumLifetime(price: String)
  case privacy
  case terms
  case restore
  case pendingTitle
  case pendingText
  case ok
  case offlineTitle
  case offlineText
  case manageSubscription
  /// What VoiceOver says for a card's close icon.
  case close

  /// Every text, with `price` in those that hold one.
  public static func all(price: String) -> [PremiumText] {
    [
      .startMonthly(price: price), .startMonthlyTerms, .startMonthlyTermsNoOffer,
      .startLifetime(price: price), .startLifetimeTerms,
      .endedTitle, .endedText, .endedButton(price: price),
      .premiumMonthly(price: price), .premiumLifetime(price: price),
      .privacy, .terms, .restore, .pendingTitle, .pendingText, .ok,
      .offlineTitle, .offlineText, .manageSubscription, .close,
    ]
  }

  /// The text's key in `Premium.xcstrings`: its case's name.
  public var key: String { String(describing: resource.key) }

  /// The generated accessor, so that a key the catalogue lacks fails the build.
  var resource: String.Premium {
    switch self {
    case let .startMonthly(price): .startMonthly(price)
    case .startMonthlyTerms: .startMonthlyTerms
    case .startMonthlyTermsNoOffer: .startMonthlyTermsNoOffer
    case let .startLifetime(price): .startLifetime(price)
    case .startLifetimeTerms: .startLifetimeTerms
    case .endedTitle: .endedTitle
    case .endedText: .endedText
    case let .endedButton(price): .endedButton(price)
    case let .premiumMonthly(price): .premiumMonthly(price)
    case let .premiumLifetime(price): .premiumLifetime(price)
    case .privacy: .privacy
    case .terms: .terms
    case .restore: .restore
    case .pendingTitle: .pendingTitle
    case .pendingText: .pendingText
    case .ok: .ok
    case .offlineTitle: .offlineTitle
    case .offlineText: .offlineText
    case .manageSubscription: .manageSubscription
    case .close: .close
    }
  }
}
