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

  func testItReadsADateAndTimeOrADateAlone() {
    for text in [
      "2017-09-01T00:00:00Z", "2017-09-01T00:00:00.000Z", "2017-09-01T02:00:00+02:00",
      "2017-08-31T19:00:00-05:00", "2017-09-01", " 2017-09-01 ",
    ] {
      var info = full
      info["PREMIUM_LEGACY_DATE"] = text
      let configuration = PremiumConfiguration(infoDictionary: info)
      XCTAssertEqual(configuration.cutOffDate, cutOff, text)
      XCTAssertEqual(configuration.problems, [], text)
    }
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

  func testATextInAnyOtherFormIsReportedAndNobodyIsAnEarlierBuyer() {
    for text in [
      "September 2017", "01-09-17", "17-09-01", "01-09-2017", "01.09.2017", "09/01/2017", "2017-9-1", "20170901",
      "12017-09-01", "2017-09-01 and later", "2017-09-01 00:00:00Z", "2017-09-01T00:00:00", "2017-09-01T00:00Z",
      "17-09-01T00:00:00Z", "2017-09-01T00:00:00Zulu", "2017-09-01T00:00:00+0200", "1504224000",
    ] {
      assertUnreadable(text)
    }
  }

  func testADayOrATimeThatDoesNotExistIsReported() {
    for text in [
      "2017-02-29", "2017-02-30T00:00:00Z", "2017-13-01", "2017-09-31", "2017-09-00", "2017-09-01T25:00:00Z",
      "2017-09-01T24:00:00Z", "2017-09-01T00:60:00Z", "2017-09-01T00:00:00+25:00",
    ] {
      assertUnreadable(text)
    }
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

  private func assertUnreadable(_ text: String, line: UInt = #line) {
    var info = full
    info["PREMIUM_LEGACY_DATE"] = text
    let configuration = PremiumConfiguration(infoDictionary: info)
    XCTAssertNil(configuration.cutOffDate, text, line: line)
    XCTAssertEqual(configuration.problems, [.unreadableCutOffDate(text)], text, line: line)
    let download = OriginalDownload(build: "1", purchaseDate: .distantPast)
    XCTAssertFalse(configuration.earlierBuyerRule.isEarlierBuyer(download), text, line: line)
  }
}
