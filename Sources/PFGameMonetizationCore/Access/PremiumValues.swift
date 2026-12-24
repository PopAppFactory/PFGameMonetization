// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// The two ways to buy Premium.
public enum PremiumPlan: String, CaseIterable, Equatable, Sendable {
  /// The monthly subscription, whose introductory offer is a free week.
  case monthly
  /// One payment, for good. The App Store has no free trial for a one-time purchase, so it is paid
  /// at once.
  case lifetime
}

/// What the account has bought, read from verified transactions only.
public enum PremiumOwnership: Equatable, Sendable {
  case nothing
  /// A subscription whose latest transaction has expired or been revoked.
  case lapsed
  case subscribed
  case lifetime
}

/// What the App Store's record of the app's first download says.
public enum DownloadRecord: Equatable, Sendable {
  /// Not read yet.
  case notRead
  /// The read failed for want of a network.
  case offline
  /// The record is missing or fails verification.
  case unverified
  /// A verified first download that the app's `EarlierBuyerRule` counts as bought.
  case earlierBuyer
  /// A verified first download that the rule does not count, or one outside production.
  case notEarlierBuyer
}

/// The two display prices, as the store formats them, and the monthly product's free week.
public struct PremiumPrices: Equatable, Sendable {
  public var monthly: String?
  public var lifetime: String?
  /// Whether the monthly product's introductory offer, the free week, is open to the account.
  /// `nil` until the store has said.
  public var monthlyOfferOpen: Bool?

  public init(monthly: String?, lifetime: String?, monthlyOfferOpen: Bool? = nil) {
    self.monthly = monthly
    self.lifetime = lifetime
    self.monthlyOfferOpen = monthlyOfferOpen
  }
}

/// How a purchase ended.
public enum PurchaseOutcome: Equatable, Sendable {
  case purchased
  /// The purchase waits on someone else, such as a parent's approval.
  case pending
  case cancelled
  case failed
}

/// The verified record of the app's first download on the account.
public struct OriginalDownload: Equatable, Sendable {
  /// `AppTransaction.originalAppVersion`: the build number of the first download. The sandbox,
  /// TestFlight and Xcode answer `1.0`.
  public var build: String
  /// `AppTransaction.originalPurchaseDate`.
  public var purchaseDate: Date

  public init(build: String, purchaseDate: Date) {
    self.build = build
    self.purchaseDate = purchaseDate
  }
}

/// Decides whether a first download counts as a purchase of the app, made while it was paid.
public struct EarlierBuyerRule: Sendable {
  /// `nil` in `nobody`.
  private let decide: (@Sendable (OriginalDownload) -> Bool)?

  public init(_ decide: @escaping @Sendable (OriginalDownload) -> Bool) {
    self.decide = decide
  }

  private init() {
    decide = nil
  }

  /// Whether the app has set a rule, so that its answer holds for good.
  var isSet: Bool { decide != nil }

  public func isEarlierBuyer(_ download: OriginalDownload) -> Bool {
    decide?(download) ?? false
  }

  /// A first download before `cutOff`, the moment the app went free, is an earlier buyer.
  public static func downloadedBefore(_ cutOff: Date) -> EarlierBuyerRule {
    EarlierBuyerRule { $0.purchaseDate < cutOff }
  }

  /// Nobody is an earlier buyer: the rule of an app that has no cut-off date yet. The store keeps
  /// no answer under it, so an update that sets the date still finds the earlier buyers.
  public static let nobody = EarlierBuyerRule()
}
