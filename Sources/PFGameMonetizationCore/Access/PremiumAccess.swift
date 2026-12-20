// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// Whether the player may play the Premium part of the app, and why.
public enum PremiumAccess: Equatable, Sendable {
  /// The store has not answered yet.
  case checking
  /// The download's record could not be read for want of a network.
  case offline
  /// The download's record is missing or fails verification.
  case unverified
  /// Nothing bought, and the free week never started.
  case notStarted
  /// The free week runs until `endsOn`.
  case trial(endsOn: Date)
  case subscribed
  case lifetime
  /// The free week is over, or the subscription has lapsed.
  case ended

  /// Play is open in `.trial`, `.subscribed` and `.lifetime` only.
  public var isPlayable: Bool {
    switch self {
    case .trial, .subscribed, .lifetime: true
    case .checking, .offline, .unverified, .notStarted, .ended: false
    }
  }

  /// The access rule. What the account bought decides first, then the download's record, then
  /// the free week.
  ///
  /// A verified purchase opens play whatever the record says. The free week opens play only once
  /// the record is verified.
  ///
  /// - Parameters:
  ///   - ownership: `nil` until the store has read the account's transactions.
  ///   - record: What the App Store's record of the first download says.
  ///   - trialEnd: When the free week ends, or `nil` if it never started.
  ///   - now: The time to compare `trialEnd` with.
  public static func rule(
    ownership: PremiumOwnership?,
    record: DownloadRecord,
    trialEnd: Date?,
    now: Date
  ) -> PremiumAccess {
    guard let ownership else { return .checking }
    switch ownership {
    case .lifetime: return .lifetime
    case .subscribed: return .subscribed
    case .nothing, .lapsed: break
    }
    switch record {
    case .notRead: return .checking
    case .offline: return .offline
    case .unverified: return .unverified
    case .earlierBuyer: return .lifetime
    case .notEarlierBuyer: break
    }
    if let trialEnd {
      return trialEnd > now ? .trial(endsOn: trialEnd) : .ended
    }
    return ownership == .lapsed ? .ended : .notStarted
  }
}
