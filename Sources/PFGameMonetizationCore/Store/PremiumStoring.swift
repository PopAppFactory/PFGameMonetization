// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import UIKit

/// The store the access model reads: what the account owns, the download's record and the prices,
/// and the purchases, restores and Manage subscription.
///
/// `AppStorePremiumStore` answers it with StoreKit 2. In DEBUG builds `SimulatedPremiumStore`
/// answers it without the App Store.
public protocol PremiumStoring: AnyObject {
  /// What the account owns; `nil` until the entitlements are read.
  var ownership: AnyPublisher<PremiumOwnership?, Never> { get }
  /// What the App Store's record of the first download says.
  var record: AnyPublisher<DownloadRecord, Never> { get }
  /// The display prices; `nil` until the products are read.
  var prices: AnyPublisher<PremiumPrices?, Never> { get }
  /// Reads the entitlements, the record and the products again.
  func validate()
  /// Buys `plan`. The publisher sends one outcome.
  func purchase(_ plan: PremiumPlan) -> AnyPublisher<PurchaseOutcome, Never>
  /// Asks the App Store for the account's purchases. The publisher sends once, when it is done.
  func restore() -> AnyPublisher<Void, Never>
  /// Shows the system's Manage subscription sheet.
  func manageSubscriptions(in scene: UIWindowScene)
}
