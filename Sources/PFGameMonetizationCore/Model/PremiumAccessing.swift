// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation
import UIKit

/// What the flow and the app read and ask of the access model. Tests stub it.
public protocol PremiumAccessing: AnyObject {
  /// The access now, then each change once.
  var access: AnyPublisher<PremiumAccess, Never> { get }
  var currentAccess: PremiumAccess { get }
  /// One access, then done: the access at once if it is not `.checking`; else the first access
  /// that is not; else `.offline` once `limit` seconds have passed on the clock.
  func settledAccess(limit: TimeInterval) -> AnyPublisher<PremiumAccess, Never>
  /// The prices now, then each change.
  var prices: AnyPublisher<PremiumPrices?, Never> { get }
  var currentPrices: PremiumPrices? { get }
  /// Starts the package's free week, unless it has started before.
  func startTrial()
  func purchase(_ plan: PremiumPlan) -> AnyPublisher<PurchaseOutcome, Never>
  func restore() -> AnyPublisher<Void, Never>
  /// Asks the store to read the entitlements and the download's record again.
  func revalidate()
  func manageSubscriptions(in scene: UIWindowScene)
}

public extension PremiumAccessing {
  /// `settledAccess(limit:)` with the package's limit, `PremiumAccessModel.settleLimit`.
  func settledAccess() -> AnyPublisher<PremiumAccess, Never> {
    settledAccess(limit: PremiumAccessModel.settleLimit)
  }
}
