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
  /// Nothing bought.
  case notStarted
  /// The monthly subscription runs, its free week included.
  case subscribed
  case lifetime
  /// The subscription has lapsed, during its free week or after it.
  case ended

  /// Play is open in `.subscribed` and `.lifetime` only.
  public var isPlayable: Bool {
    switch self {
    case .subscribed, .lifetime: true
    case .checking, .offline, .unverified, .notStarted, .ended: false
    }
  }

  /// The access rule. What the account bought decides first, then the download's record.
  ///
  /// A verified purchase opens play whatever the record says.
  ///
  /// - Parameters:
  ///   - ownership: `nil` until the store has read the account's transactions.
  ///   - record: What the App Store's record of the first download says.
  public static func rule(ownership: PremiumOwnership?, record: DownloadRecord) -> PremiumAccess {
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
    case .notEarlierBuyer: return ownership == .lapsed ? .ended : .notStarted
    }
  }
}
