// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// Keeps every answer in memory, for tests and for the pilot's forced access.
public final class InMemoryPremiumStore: TrialStoring, EarlierBuyerStoring, PremiumPromptStoring {

  public private(set) var trialEnd: Date?
  public private(set) var isEarlierBuyer: Bool?
  public private(set) var startCardClosed: Bool

  public init(trialEnd: Date? = nil, isEarlierBuyer: Bool? = nil, startCardClosed: Bool = false) {
    self.trialEnd = trialEnd
    self.isEarlierBuyer = isEarlierBuyer
    self.startCardClosed = startCardClosed
  }

  public func setTrialEnd(_ end: Date) {
    trialEnd = end
  }

  public func setEarlierBuyer(_ isEarlierBuyer: Bool) {
    self.isEarlierBuyer = isEarlierBuyer
  }

  public func setStartCardClosed() {
    startCardClosed = true
  }
}
