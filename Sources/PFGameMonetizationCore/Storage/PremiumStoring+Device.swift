// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// Keeps when the package's free week ends.
public protocol TrialStoring: AnyObject {
  /// `nil` until the free week starts.
  var trialEnd: Date? { get }
  func setTrialEnd(_ end: Date)
}

/// Keeps the answer of the download's record once it holds for good: read in production, under a
/// rule the app has set.
public protocol EarlierBuyerStoring: AnyObject {
  /// `nil` until such an answer has been read.
  var isEarlierBuyer: Bool? { get }
  func setEarlierBuyer(_ isEarlierBuyer: Bool)
}

/// Keeps whether the start card has closed on this install.
public protocol PremiumPromptStoring: AnyObject {
  var startCardClosed: Bool { get }
  func setStartCardClosed()
}
