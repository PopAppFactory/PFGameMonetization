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
      if case let .verified(transaction) = result, await !Self.waitsForApproval(transaction) {
        answer.append(Self.entitlement(transaction))
      }
    }
    return answer
  }

  func latestTransaction(for id: String) async -> StoreEntitlement? {
    guard case let .verified(transaction)? = await Transaction.latest(for: id),
          await !Self.waitsForApproval(transaction) else { return nil }
    return Self.entitlement(transaction)
  }

  func sync() async throws {
    try await AppStore.sync()
  }

  func updates() -> AsyncStream<StoreEntitlement> {
    AsyncStream { continuation in
      var tasks = [Task.detached {
        for await result in Transaction.updates {
          guard case let .verified(transaction) = result, await !Self.waitsForApproval(transaction) else { continue }
          await transaction.finish()
          continuation.yield(Self.entitlement(transaction))
        }
        continuation.finish()
      }]
      #if DEBUG
      // Xcode's test store delivers a request for approval once, before the parent answers. The approval
      // then comes as a change of the subscription's state alone.
      tasks.append(Task.detached {
        for await status in Product.SubscriptionInfo.Status.updates where status.state == .subscribed {
          guard case let .verified(transaction) = status.transaction, transaction.environment == .xcode else { continue }
          await transaction.finish()
          continuation.yield(Self.entitlement(transaction))
        }
      })
      #endif
      continuation.onTermination = { [tasks] _ in tasks.forEach { $0.cancel() } }
    }
  }

  @MainActor func showManageSubscriptions(in scene: UIWindowScene) async {
    try? await AppStore.showManageSubscriptions(in: scene)
  }

  /// Whether the transaction is an Ask to Buy request that no parent has approved yet.
  ///
  /// The App Store makes no transaction for such a request. Xcode's test store does (iOS 27.2 and
  /// 27.3): once the app comes back to the front, from the App Store's own message too, it lists the
  /// request as bought. Only the subscription's state, 0 in place of `.subscribed`, tells it from a
  /// purchase. A request for lifetime has no state, so there the test store opens the app before the
  /// parent answers.
  private static func waitsForApproval(_ transaction: Transaction) async -> Bool {
    #if DEBUG
    guard transaction.environment == .xcode, transaction.productType == .autoRenewable else { return false }
    return await transaction.subscriptionStatus?.state.rawValue == 0
    #else
    return false
    #endif
  }

  private static func entitlement(_ transaction: Transaction) -> StoreEntitlement {
    StoreEntitlement(
      productID: transaction.productID,
      revoked: transaction.revocationDate != nil,
      expirationDate: transaction.expirationDate)
  }
}
