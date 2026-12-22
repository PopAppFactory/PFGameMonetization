// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import StoreKit
import UIKit

/// A product as the store reads it.
struct StoreProduct: Equatable, Sendable {
  let id: String
  let displayPrice: String
  /// For a subscription: whether its introductory offer is open to the account. `nil` for a
  /// product with no offer.
  let introductoryOfferOpen: Bool?
}

/// A verified transaction that the account holds.
struct StoreEntitlement: Equatable, Sendable {
  let productID: String
  let revoked: Bool
  let expirationDate: Date?
}

/// How a StoreKit purchase ended.
enum StorePurchaseResult: Equatable, Sendable {
  /// The transaction it made.
  case verified(StoreEntitlement)
  case unverified
  case pending
  case cancelled
  case failed
}

/// The StoreKit calls `AppStorePremiumStore` makes, so its rules can be tested without a host
/// app, where StoreKit testing loads no products.
protocol StoreKitClient: Sendable {
  func products(for ids: [String]) async throws -> [StoreProduct]
  /// Buys the product, and finishes a verified transaction.
  func purchase(_ id: String) async -> StorePurchaseResult
  /// `Transaction.currentEntitlements`, verified only.
  func entitlements() async -> [StoreEntitlement]
  /// `Transaction.latest(for:)`, verified only.
  func latestTransaction(for id: String) async -> StoreEntitlement?
  /// `AppStore.sync()`.
  func sync() async throws
  /// Each verified transaction that `Transaction.updates` delivers, after finishing it.
  func updates() -> AsyncStream<StoreEntitlement>
  @MainActor func showManageSubscriptions(in scene: UIWindowScene) async
}

/// StoreKit 2.
final class LiveStoreKitClient: StoreKitClient {

  func products(for ids: [String]) async throws -> [StoreProduct] {
    var answer: [StoreProduct] = []
    for product in try await Product.products(for: ids) {
      var offerOpen: Bool?
      if let subscription = product.subscription, subscription.introductoryOffer != nil {
        offerOpen = await subscription.isEligibleForIntroOffer
      }
      answer.append(StoreProduct(id: product.id, displayPrice: product.displayPrice, introductoryOfferOpen: offerOpen))
    }
    return answer
  }

  func purchase(_ id: String) async -> StorePurchaseResult {
    do {
      guard let product = try await Product.products(for: [id]).first else { return .failed }
      switch try await product.purchase() {
      case let .success(.verified(transaction)):
        await transaction.finish()
        return .verified(Self.entitlement(transaction))
      case .success(.unverified):
        return .unverified
      case .pending:
        return .pending
      case .userCancelled:
        return .cancelled
      @unknown default:
        return .failed
      }
    } catch {
      return .failed
    }
  }

  func entitlements() async -> [StoreEntitlement] {
    var answer: [StoreEntitlement] = []
    for await result in Transaction.currentEntitlements {
      if case let .verified(transaction) = result {
        answer.append(Self.entitlement(transaction))
      }
    }
    return answer
  }

  func latestTransaction(for id: String) async -> StoreEntitlement? {
    guard case let .verified(transaction)? = await Transaction.latest(for: id) else { return nil }
    return Self.entitlement(transaction)
  }

  func sync() async throws {
    try await AppStore.sync()
  }

  func updates() -> AsyncStream<StoreEntitlement> {
    AsyncStream { continuation in
      let task = Task.detached {
        for await result in Transaction.updates {
          guard case let .verified(transaction) = result else { continue }
          await transaction.finish()
          continuation.yield(Self.entitlement(transaction))
        }
        continuation.finish()
      }
      continuation.onTermination = { _ in task.cancel() }
    }
  }

  @MainActor func showManageSubscriptions(in scene: UIWindowScene) async {
    try? await AppStore.showManageSubscriptions(in: scene)
  }

  private static func entitlement(_ transaction: Transaction) -> StoreEntitlement {
    StoreEntitlement(
      productID: transaction.productID,
      revoked: transaction.revocationDate != nil,
      expirationDate: transaction.expirationDate)
  }
}
