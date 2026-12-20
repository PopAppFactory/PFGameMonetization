// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

@testable import PFGameMonetizationCore
import XCTest

final class PremiumDeviceStoreTests: XCTestCase {

  func testKeychainStoreKeepsTheWeekAndTheAnswerUnderTheirAccounts() {
    let items = KeychainItemsFake()
    let store = KeychainPremiumStore(items: items)
    XCTAssertNil(store.trialEnd)
    XCTAssertNil(store.isEarlierBuyer)

    let end = Date(timeIntervalSince1970: 1_800_000_123.5)
    store.setTrialEnd(end)
    store.setEarlierBuyer(true)

    XCTAssertEqual(store.trialEnd, end)
    XCTAssertEqual(store.isEarlierBuyer, true)
    XCTAssertEqual(items.values, ["freeWeekEnd": "1800000123.5", "earlierBuyer": "true"])

    store.setEarlierBuyer(false)
    XCTAssertEqual(KeychainPremiumStore(items: items).isEarlierBuyer, false)

    store.removeAll()
    XCTAssertEqual(items.values, [:])
    XCTAssertNil(store.trialEnd)
  }

  func testKeychainStoreReadsNoWeekFromAnItemItCannotParse() {
    let items = KeychainItemsFake()
    items.values["freeWeekEnd"] = "soon"
    items.values["earlierBuyer"] = "maybe"
    let store = KeychainPremiumStore(items: items)
    XCTAssertNil(store.trialEnd)
    XCTAssertNil(store.isEarlierBuyer)
  }

  func testKeychainStoreServiceEndsWithPremium() {
    XCTAssertTrue(KeychainPremiumStore.defaultService.hasSuffix(".premium"))
  }

  func testUserDefaultsStoreKeepsTheStartCardUnderItsKey() throws {
    let suite = "PFGameMonetizationTests.\(UUID().uuidString)"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = UserDefaultsPromptStore(defaults: defaults)
    XCTAssertFalse(store.startCardClosed)

    store.setStartCardClosed()

    XCTAssertTrue(UserDefaultsPromptStore(defaults: defaults).startCardClosed)
    XCTAssertTrue(defaults.bool(forKey: "PFGameMonetization.startCardClosed"))
    store.removeAll()
    XCTAssertFalse(store.startCardClosed)
  }

  func testInMemoryStoreKeepsAllThree() {
    let store = InMemoryPremiumStore()
    let end = Date(timeIntervalSince1970: 42)
    store.setTrialEnd(end)
    store.setEarlierBuyer(false)
    store.setStartCardClosed()
    XCTAssertEqual(store.trialEnd, end)
    XCTAssertEqual(store.isEarlierBuyer, false)
    XCTAssertTrue(store.startCardClosed)
  }
}

private final class KeychainItemsFake: KeychainItems {
  var values: [String: String] = [:]
  func string(for account: String) -> String? { values[account] }
  func set(_ value: String, for account: String) { values[account] = value }
  func remove(_ account: String) { values[account] = nil }
}
