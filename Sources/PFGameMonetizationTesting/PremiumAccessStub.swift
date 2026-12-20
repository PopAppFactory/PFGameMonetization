// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import Combine
import Foundation
import UIKit

/// Access as the test sends it, `.lifetime` by default, with a record of each call.
public final class PremiumAccessStub: PremiumAccessing {

  public enum Call: Equatable {
    case settledAccess(limit: TimeInterval)
    case startTrial
    case purchase(PremiumPlan)
    case restore
    case revalidate
    case manageSubscriptions
  }

  public let accessSubject: CurrentValueSubject<PremiumAccess, Never>
  public let pricesSubject: CurrentValueSubject<PremiumPrices?, Never>
  /// How each purchase ends at once; `nil` leaves it waiting for `endPurchase(_:)`.
  public var purchaseOutcome: PurchaseOutcome?
  /// Whether each restore ends at once; `false` leaves it waiting for `endRestore()`.
  public var restoreEndsAtOnce = true
  public private(set) var calls: [Call] = []

  public init(
    access: PremiumAccess = .lifetime,
    prices: PremiumPrices? = PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true),
    purchaseOutcome: PurchaseOutcome? = .purchased
  ) {
    accessSubject = CurrentValueSubject(access)
    pricesSubject = CurrentValueSubject(prices)
    self.purchaseOutcome = purchaseOutcome
  }

  public func endPurchase(_ outcome: PurchaseOutcome) {
    purchaseEnds.send(outcome)
  }

  public func endRestore() {
    restoreEnds.send(())
  }

  // MARK: - PremiumAccessing

  public var access: AnyPublisher<PremiumAccess, Never> {
    accessSubject.removeDuplicates().eraseToAnyPublisher()
  }

  public var currentAccess: PremiumAccess { accessSubject.value }

  public func settledAccess(limit: TimeInterval) -> AnyPublisher<PremiumAccess, Never> {
    calls.append(.settledAccess(limit: limit))
    return accessSubject.first { $0 != .checking }.eraseToAnyPublisher()
  }

  public var prices: AnyPublisher<PremiumPrices?, Never> { pricesSubject.eraseToAnyPublisher() }

  public var currentPrices: PremiumPrices? { pricesSubject.value }

  public func startTrial() {
    calls.append(.startTrial)
  }

  public func purchase(_ plan: PremiumPlan) -> AnyPublisher<PurchaseOutcome, Never> {
    calls.append(.purchase(plan))
    if let purchaseOutcome {
      return Just(purchaseOutcome).eraseToAnyPublisher()
    }
    return purchaseEnds.first().eraseToAnyPublisher()
  }

  public func restore() -> AnyPublisher<Void, Never> {
    calls.append(.restore)
    if restoreEndsAtOnce {
      return Just(()).eraseToAnyPublisher()
    }
    return restoreEnds.first().eraseToAnyPublisher()
  }

  public func revalidate() {
    calls.append(.revalidate)
  }

  public func manageSubscriptions(in scene: UIWindowScene) {
    calls.append(.manageSubscriptions)
  }

  // MARK: - Private

  private let purchaseEnds = PassthroughSubject<PurchaseOutcome, Never>()
  private let restoreEnds = PassthroughSubject<Void, Never>()
}
#endif
