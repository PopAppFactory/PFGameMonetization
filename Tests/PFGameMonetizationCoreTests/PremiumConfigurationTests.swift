// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationCore
import XCTest

final class PremiumConfigurationTests: XCTestCase {

  private let full: [String: Any] = [
    "IN_APP_PURCHASE_PRODUCT_ID_SUBSCRIPTION_MONTHLY": "com.example.app.monthly",
    "IN_APP_PURCHASE_PRODUCT_ID_LIFETIME": "com.example.app.lifetime",
    "PREMIUM_LEGACY_DATE": "2017-09-01T00:00:00Z",
    "PRIVACY_LINK": "https://example.com/privacy",
    "TERMS_LINK": "https://example.com/terms",
  ]

  private let cutOff = Date(timeIntervalSince1970: 1_504_224_000)  // 2017-09-01T00:00:00Z

  func testItReadsEveryKey() {
    let configuration = PremiumConfiguration(infoDictionary: full)
    XCTAssertEqual(configuration.monthlyProductID, "com.example.app.monthly")
    XCTAssertEqual(configuration.lifetimeProductID, "com.example.app.lifetime")
    XCTAssertEqual(configuration.productID(for: .monthly), "com.example.app.monthly")
    XCTAssertEqual(configuration.productID(for: .lifetime), "com.example.app.lifetime")
    XCTAssertEqual(configuration.cutOffDate, cutOff)
    XCTAssertEqual(configuration.privacyURL, URL(string: "https://example.com/privacy"))
    XCTAssertEqual(configuration.termsURL, URL(string: "https://example.com/terms"))
    XCTAssertEqual(configuration.problems, [])
  }

  func testThePurchasesAnOlderVersionSoldAreOptional() {
    XCTAssertEqual(PremiumConfiguration(infoDictionary: full).earlierProductIDs, [])
    var info = full
    info["PREMIUM_EARLIER_PRODUCT_IDS"] = ["com.example.app.set_1", " ", " com.example.app.set_2 "]
    let configuration = PremiumConfiguration(infoDictionary: info)
    XCTAssertEqual(configuration.earlierProductIDs, ["com.example.app.set_1", "com.example.app.set_2"])
    XCTAssertEqual(configuration.problems, [])
  }

  func testTheCutOffDateDecidesWhoIsAnEarlierBuyer() {
    let rule = PremiumConfiguration(infoDictionary: full).earlierBuyerRule
    XCTAssertTrue(rule.isEarlierBuyer(OriginalDownload(build: "2017.7.16", purchaseDate: cutOff.addingTimeInterval(-1))))
    XCTAssertFalse(rule.isEarlierBuyer(OriginalDownload(build: "26121501", purchaseDate: cutOff)))
  }

  func testADateWithoutATimeIsMidnightUTC() {
    var info = full
    info["PREMIUM_LEGACY_DATE"] = "2017-09-01"
    XCTAssertEqual(PremiumConfiguration(infoDictionary: info).cutOffDate, cutOff)
  }

  func testAMissingOrEmptyKeyIsReported() {
    var info = full
    info["IN_APP_PURCHASE_PRODUCT_ID_LIFETIME"] = ""
    info["PRIVACY_LINK"] = nil
    let configuration = PremiumConfiguration(infoDictionary: info)
    XCTAssertNil(configuration.lifetimeProductID)
    XCTAssertNil(configuration.privacyURL)
    XCTAssertEqual(configuration.problems, [.missing("IN_APP_PURCHASE_PRODUCT_ID_LIFETIME")])
  }

  func testWithoutADateNobodyIsAnEarlierBuyerAndItIsReported() {
    var info = full
    info["PREMIUM_LEGACY_DATE"] = nil
    let configuration = PremiumConfiguration(infoDictionary: info)
    XCTAssertNil(configuration.cutOffDate)
    XCTAssertEqual(configuration.problems, [.missing("PREMIUM_LEGACY_DATE")])
    XCTAssertFalse(configuration.earlierBuyerRule.isEarlierBuyer(OriginalDownload(build: "1", purchaseDate: .distantPast)))
  }

  func testADateThatDoesNotParseIsReported() {
    var info = full
    info["PREMIUM_LEGACY_DATE"] = "September 2017"
    let configuration = PremiumConfiguration(infoDictionary: info)
    XCTAssertNil(configuration.cutOffDate)
    XCTAssertEqual(configuration.problems, [.unreadableCutOffDate("September 2017")])
    XCTAssertFalse(configuration.earlierBuyerRule.isEarlierBuyer(OriginalDownload(build: "1", purchaseDate: .distantPast)))
  }

  func testAnAppsOwnRuleWinsAndNeedsNoDate() {
    var info = full
    info["PREMIUM_LEGACY_DATE"] = nil
    let rule = EarlierBuyerRule { $0.build.hasPrefix("2017.") }
    let configuration = PremiumConfiguration(infoDictionary: info, earlierBuyerRule: rule)
    XCTAssertEqual(configuration.problems, [])
    XCTAssertTrue(configuration.earlierBuyerRule.isEarlierBuyer(OriginalDownload(build: "2017.7.16", purchaseDate: .now)))
    XCTAssertFalse(configuration.earlierBuyerRule.isEarlierBuyer(OriginalDownload(build: "26121501", purchaseDate: .distantPast)))
  }
}
