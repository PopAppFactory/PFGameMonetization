// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

@testable import PFGameMonetizationCore
import XCTest

final class PremiumDeviceStoreTests: XCTestCase {

  func testKeychainStoreKeepsTheAnswerUnderItsAccount() {
    let items = KeychainItemsFake()
    let store = KeychainPremiumStore(items: items)
    XCTAssertNil(store.isEarlierBuyer)

    store.setEarlierBuyer(true)

    XCTAssertEqual(store.isEarlierBuyer, true)
    XCTAssertEqual(items.values, ["earlierBuyer": "true"])

    store.setEarlierBuyer(false)
    XCTAssertEqual(KeychainPremiumStore(items: items).isEarlierBuyer, false)

    store.removeAll()
    XCTAssertEqual(items.values, [:])
    XCTAssertNil(store.isEarlierBuyer)
  }

  func testKeychainStoreReadsNoAnswerFromAnItemItCannotParse() {
    let items = KeychainItemsFake()
    items.values["earlierBuyer"] = "maybe"
    let store = KeychainPremiumStore(items: items)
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

  func testInMemoryStoreKeepsBoth() {
    let store = InMemoryPremiumStore()
    store.setEarlierBuyer(false)
    store.setStartCardClosed()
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
