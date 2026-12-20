// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import Combine
import UIKit

/// A store whose answers the test sends, and which records each call.
public final class PremiumStoreFake: PremiumStoring {

  public enum Call: Equatable {
    case validate
    case purchase(PremiumPlan)
    case restore
    case manageSubscriptions
  }

  public let ownershipSubject: CurrentValueSubject<PremiumOwnership?, Never>
  public let recordSubject: CurrentValueSubject<DownloadRecord, Never>
  public let pricesSubject: CurrentValueSubject<PremiumPrices?, Never>
  /// How each purchase ends at once; `nil` leaves it waiting for `endPurchase(_:)`.
  public var purchaseOutcome: PurchaseOutcome?
  public private(set) var calls: [Call] = []

  public init(
    ownership: PremiumOwnership? = nil,
    record: DownloadRecord = .notRead,
    prices: PremiumPrices? = nil
  ) {
    ownershipSubject = CurrentValueSubject(ownership)
    recordSubject = CurrentValueSubject(record)
    pricesSubject = CurrentValueSubject(prices)
  }

  /// Ends the purchases that wait.
  public func endPurchase(_ outcome: PurchaseOutcome) {
    purchaseSubject.send(outcome)
  }

  /// Ends the restores that wait.
  public func endRestore() {
    restoreSubject.send(())
  }

  // MARK: - PremiumStoring

  public var ownership: AnyPublisher<PremiumOwnership?, Never> { ownershipSubject.eraseToAnyPublisher() }
  public var record: AnyPublisher<DownloadRecord, Never> { recordSubject.eraseToAnyPublisher() }
  public var prices: AnyPublisher<PremiumPrices?, Never> { pricesSubject.eraseToAnyPublisher() }

  public func validate() {
    calls.append(.validate)
  }

  public func purchase(_ plan: PremiumPlan) -> AnyPublisher<PurchaseOutcome, Never> {
    calls.append(.purchase(plan))
    if let purchaseOutcome {
      return Just(purchaseOutcome).eraseToAnyPublisher()
    }
    return purchaseSubject.first().eraseToAnyPublisher()
  }

  public func restore() -> AnyPublisher<Void, Never> {
    calls.append(.restore)
    return restoreSubject.first().eraseToAnyPublisher()
  }

  public func manageSubscriptions(in scene: UIWindowScene) {
    calls.append(.manageSubscriptions)
  }

  // MARK: - Private

  private let purchaseSubject = PassthroughSubject<PurchaseOutcome, Never>()
  private let restoreSubject = PassthroughSubject<Void, Never>()
}
#endif
