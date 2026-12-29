// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import os

/// What an app's Info.plist says about its Premium: the two product IDs, the cut-off date, the two
/// links, and any purchase an older version sold.
public struct PremiumConfiguration: Sendable {

  /// The Info.plist keys the configuration reads.
  public enum Key {
    public static let monthlyProductID = "IN_APP_PURCHASE_PRODUCT_ID_SUBSCRIPTION_MONTHLY"
    public static let lifetimeProductID = "IN_APP_PURCHASE_PRODUCT_ID_LIFETIME"
    /// The moment the app went free, in one of two ISO 8601 forms: `2017-09-01T00:00:00Z`, where an
    /// offset such as `+02:00` can stand for the `Z`, or `2017-09-01`, that day's midnight in UTC.
    public static let cutOffDate = "PREMIUM_LEGACY_DATE"
    public static let privacyLink = "PRIVACY_LINK"
    public static let termsLink = "TERMS_LINK"
    /// The one-time purchases an older version sold that keep everything open, an array of product
    /// IDs. An app that sold none leaves the key out.
    public static let earlierProductIDs = "PREMIUM_EARLIER_PRODUCT_IDS"
  }

  /// A key the configuration needs and could not use.
  public enum Problem: Equatable, Sendable {
    /// The key is absent or empty.
    case missing(String)
    /// `PREMIUM_LEGACY_DATE` holds this text, which has neither of the key's two forms, or names a
    /// day that does not exist.
    case unreadableCutOffDate(String)
  }

  public var monthlyProductID: String?
  public var lifetimeProductID: String?
  /// The moment the app went free; a first download before it is an earlier buyer.
  public var cutOffDate: Date?
  /// The privacy policy. Without it the cards show no Privacy Policy link.
  public var privacyURL: URL?
  /// The terms. Without them the cards show no Terms and Conditions link.
  public var termsURL: URL?
  /// The one-time purchases an older version sold: whoever owns one has lifetime access.
  public var earlierProductIDs: [String]
  /// Decides who is an earlier buyer: the app's rule, else `.downloadedBefore(cutOffDate)`, else
  /// `.nobody`.
  public var earlierBuyerRule: EarlierBuyerRule
  /// What the configuration could not read. Each problem is also logged once.
  public var problems: [Problem]

  /// Reads the configuration from `bundle`'s Info.plist.
  ///
  /// - Parameter earlierBuyerRule: The app's own rule. Without one, the rule is
  ///   `.downloadedBefore` the cut-off date.
  public init(bundle: Bundle = .main, earlierBuyerRule: EarlierBuyerRule? = nil) {
    self.init(infoDictionary: bundle.infoDictionary ?? [:], earlierBuyerRule: earlierBuyerRule)
  }

  /// Reads the configuration from an Info.plist's keys and values.
  public init(infoDictionary info: [String: Any], earlierBuyerRule: EarlierBuyerRule? = nil) {
    func text(_ key: String) -> String? {
      guard let value = (info[key] as? String)?.trimmingCharacters(in: .whitespaces), !value.isEmpty else {
        return nil
      }
      return value
    }
    var problems: [Problem] = []
    monthlyProductID = text(Key.monthlyProductID)
    lifetimeProductID = text(Key.lifetimeProductID)
    if monthlyProductID == nil { problems.append(.missing(Key.monthlyProductID)) }
    if lifetimeProductID == nil { problems.append(.missing(Key.lifetimeProductID)) }
    privacyURL = text(Key.privacyLink).flatMap(URL.init(string:))
    termsURL = text(Key.termsLink).flatMap(URL.init(string:))
    earlierProductIDs = (info[Key.earlierProductIDs] as? [String] ?? [])
      .map { $0.trimmingCharacters(in: .whitespaces) }
      .filter { !$0.isEmpty }

    let dateText = text(Key.cutOffDate)
    cutOffDate = dateText.flatMap(Self.date(from:))
    if let earlierBuyerRule {
      self.earlierBuyerRule = earlierBuyerRule
    } else if let cutOffDate {
      self.earlierBuyerRule = .downloadedBefore(cutOffDate)
    } else {
      self.earlierBuyerRule = .nobody
      if let dateText {
        problems.append(.unreadableCutOffDate(dateText))
      } else {
        problems.append(.missing(Key.cutOffDate))
      }
    }
    self.problems = problems
    for problem in problems {
      Self.logger.error("PremiumConfiguration: \(String(describing: problem), privacy: .public)")
    }
  }

  /// A configuration from its values, for tests and for an app that reads no Info.plist.
  public init(
    monthlyProductID: String?,
    lifetimeProductID: String?,
    cutOffDate: Date? = nil,
    privacyURL: URL? = nil,
    termsURL: URL? = nil,
    earlierProductIDs: [String] = [],
    earlierBuyerRule: EarlierBuyerRule? = nil
  ) {
    self.monthlyProductID = monthlyProductID
    self.lifetimeProductID = lifetimeProductID
    self.cutOffDate = cutOffDate
    self.privacyURL = privacyURL
    self.termsURL = termsURL
    self.earlierProductIDs = earlierProductIDs
    self.earlierBuyerRule = earlierBuyerRule ?? cutOffDate.map(EarlierBuyerRule.downloadedBefore) ?? .nobody
    self.problems = []
  }

  /// The product ID of `plan`.
  public func productID(for plan: PremiumPlan) -> String? {
    switch plan {
    case .monthly: monthlyProductID
    case .lifetime: lifetimeProductID
    }
  }

  // MARK: - Private

  private static let logger = Logger(subsystem: "PFGameMonetization", category: "configuration")

  /// The date `text` names, in one of the two forms of ``Key/cutOffDate``.
  ///
  /// `ISO8601DateFormatter` alone reads `01-09-17` as a day in the year 1, drops what it cannot read
  /// after a date, and makes 2 March of 30 February. Each would move the cut-off without a word.
  private static func date(from text: String) -> Date? {
    let form = #/
      (?<day> [0-9]{4}-[0-9]{2}-[0-9]{2} )
      (?<time>
        T (?: [01][0-9] | 2[0-3] ) : [0-5][0-9] : [0-5][0-9]
        (?<fraction> \.[0-9]+ )?
        (?: Z | [+\-] (?: 0[0-9] | 1[0-4] ) : [0-5][0-9] )
      )?
      /#
    guard let match = text.wholeMatch(of: form) else { return nil }
    let formatter = ISO8601DateFormatter()
    formatter.timeZone = TimeZone(identifier: "UTC")
    formatter.formatOptions = [.withFullDate]
    let day = String(match.day)
    guard let midnight = formatter.date(from: day), formatter.string(from: midnight) == day else { return nil }
    guard match.time != nil else { return midnight }
    formatter.formatOptions = [.withInternetDateTime]
    if match.fraction != nil { formatter.formatOptions.insert(.withFractionalSeconds) }
    return formatter.date(from: text)
  }
}
