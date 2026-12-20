// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import StoreKitTest
import XCTest

/// The real Keychain and StoreKit, which answer only in a test hosted by an app: the package's own
/// tests run without one.
@MainActor
final class DeviceStoreTests: XCTestCase {

  // MARK: - Keychain

  func testTheKeychainKeepsTheFreeWeeksEndAndTheEarlierBuyersAnswer() {
    let keychain = KeychainPremiumStore(service: "playground.tests.\(UUID().uuidString)")
    defer { keychain.removeAll() }
    XCTAssertNil(keychain.trialEnd)
    XCTAssertNil(keychain.isEarlierBuyer)

    let end = Date(timeIntervalSince1970: 1_800_000_000)
    keychain.setTrialEnd(end)
    keychain.setEarlierBuyer(false)
    XCTAssertEqual(keychain.trialEnd, end)
    XCTAssertEqual(keychain.isEarlierBuyer, false)

    keychain.removeAll()
    XCTAssertNil(keychain.trialEnd)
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
