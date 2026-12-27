// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import StoreKit
import StoreKitTest
import XCTest

/// The real Keychain and StoreKit, which answer only in a test hosted by an app: the package's own
/// tests run without one.
@MainActor
final class DeviceStoreTests: XCTestCase {

  // MARK: - Keychain

  func testTheKeychainKeepsTheEarlierBuyersAnswer() {
    let keychain = KeychainPremiumStore(service: "playground.tests.\(UUID().uuidString)")
    defer { keychain.removeAll() }
    XCTAssertNil(keychain.isEarlierBuyer)

    keychain.setEarlierBuyer(false)
    XCTAssertEqual(keychain.isEarlierBuyer, false)

    keychain.removeAll()
    XCTAssertNil(keychain.isEarlierBuyer)
  }

  // MARK: - StoreKit

  func testTheAppStoreStoreReadsPricesAndTheFreeWeekFromTheStoreKitFile() async throws {
    let session = try makeSession()
    defer { session.clearTransactions() }
    let store = makeStore()

    let prices = await first(of: store.prices.compactMap { $0 }.filter { $0.monthlyOfferOpen != nil }) {
      store.validate()
    }
    XCTAssertEqual(prices?.monthlyOfferOpen, true)
    XCTAssertTrue(prices?.monthly?.contains("1.99") == true, prices?.monthly ?? "no price")
    XCTAssertTrue(prices?.lifetime?.contains("12.99") == true, prices?.lifetime ?? "no price")
    let ownership = await first(of: store.ownership.compactMap { $0 }) {}
    XCTAssertEqual(ownership, .nothing)
  }

  /// The session buys, not the store: on a simulator that has never signed in, the first
  /// `Product.purchase()` asks to sign in to an Apple Account, dialogs off or not, and a unit test
  /// cannot answer. The package's tests cover each purchase result through its StoreKit seam.
  func testALifetimeBoughtInTheStoreKitFileIsOwned() async throws {
    let session = try makeSession()
    defer { session.clearTransactions() }
    let store = makeStore()

    _ = try await session.buyProduct(identifier: "com.example.pfgamemonetization.lifetime")
    // StoreKit's own list first. On a slow machine it can trail the purchase, and a test that fails
    // here has found no fault in the store.
    guard try await isListedByStoreKit("com.example.pfgamemonetization.lifetime") else {
      return XCTFail("StoreKit's test session sold the product, and did not list it within 30 s")
    }
    let owned = await first(of: store.ownership.compactMap { $0 }.filter { $0 == .lifetime }) { store.validate() }
    XCTAssertEqual(owned, .lifetime)
  }

  // MARK: - Private

  private func makeSession() throws -> SKTestSession {
    let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Premium", withExtension: "storekit"))
    let session = try SKTestSession(contentsOf: url)
    // Resetting turns the dialogs back on, so it comes first.
    session.resetToDefaultState()
    session.disableDialogs = true
    session.clearTransactions()
    return session
  }

  private func makeStore() -> AppStorePremiumStore {
    AppStorePremiumStore(
      configuration: PremiumConfiguration(infoDictionary: [
        PremiumConfiguration.Key.monthlyProductID: "com.example.pfgamemonetization.monthly",
        PremiumConfiguration.Key.lifetimeProductID: "com.example.pfgamemonetization.lifetime",
        PremiumConfiguration.Key.cutOffDate: "2026-12-01T00:00:00Z",
      ]),
      earlierBuyerStore: InMemoryPremiumStore(),
      appTransactionReader: AppTransactionReaderStub())
  }

  /// Whether StoreKit lists the product among what the account owns, or does within 30 s.
  private func isListedByStoreKit(_ id: String) async throws -> Bool {
    let end = Date().addingTimeInterval(30)
    repeat {
      for await entitlement in Transaction.currentEntitlements {
        if case let .verified(transaction) = entitlement, transaction.productID == id { return true }
      }
      try await Task.sleep(nanoseconds: 200_000_000)
    } while Date() < end
    return false
  }

  /// The first value `publisher` sends once `start` has run, or `nil` after 10 s.
  private func first<P: Publisher>(of publisher: P, after start: () -> Void) async -> P.Output?
  where P.Failure == Never {
    let received = expectation(description: "a value")
    var value: P.Output?
    let watch = publisher.first().sink {
      value = $0
      received.fulfill()
    }
    start()
    await fulfillment(of: [received], timeout: 10)
    watch.cancel()
    return value
  }
}
