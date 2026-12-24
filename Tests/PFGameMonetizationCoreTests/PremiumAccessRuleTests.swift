// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationCore
import XCTest

final class PremiumAccessRuleTests: XCTestCase {

  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  func testUnreadOwnershipIsChecking() {
    for record in records {
      XCTAssertEqual(PremiumAccess.rule(ownership: nil, record: record), .checking)
    }
  }

  func testLifetimeAndSubscriptionWinWhateverTheRecord() {
    for record in records {
      XCTAssertEqual(PremiumAccess.rule(ownership: .lifetime, record: record), .lifetime)
      XCTAssertEqual(PremiumAccess.rule(ownership: .subscribed, record: record), .subscribed)
    }
  }

  func testTheRecordDecidesWhenNothingIsOwned() {
    for ownership in [PremiumOwnership.nothing, .lapsed] {
      XCTAssertEqual(PremiumAccess.rule(ownership: ownership, record: .notRead), .checking)
      XCTAssertEqual(PremiumAccess.rule(ownership: ownership, record: .offline), .offline)
      XCTAssertEqual(PremiumAccess.rule(ownership: ownership, record: .unverified), .unverified)
      XCTAssertEqual(PremiumAccess.rule(ownership: ownership, record: .earlierBuyer), .lifetime)
    }
  }

  func testANewDownloadIsNotStartedUntilASubscriptionHasLapsed() {
    XCTAssertEqual(PremiumAccess.rule(ownership: .nothing, record: .notEarlierBuyer), .notStarted)
    XCTAssertEqual(PremiumAccess.rule(ownership: .lapsed, record: .notEarlierBuyer), .ended)
  }

  func testPlayIsOpenInSubscribedAndLifetimeOnly() {
    XCTAssertTrue(PremiumAccess.subscribed.isPlayable)
    XCTAssertTrue(PremiumAccess.lifetime.isPlayable)
    for access in [PremiumAccess.checking, .offline, .unverified, .notStarted, .ended] {
      XCTAssertFalse(access.isPlayable, "\(access)")
    }
  }

  func testDownloadedBeforeCountsAFirstDownloadBeforeTheCutOff() {
    let rule = EarlierBuyerRule.downloadedBefore(now)
    XCTAssertTrue(rule.isEarlierBuyer(OriginalDownload(build: "2017.7.16", purchaseDate: now.addingTimeInterval(-1))))
    XCTAssertFalse(rule.isEarlierBuyer(OriginalDownload(build: "26121501", purchaseDate: now)))
    XCTAssertFalse(rule.isEarlierBuyer(OriginalDownload(build: "26121501", purchaseDate: now.addingTimeInterval(1))))
  }

  func testNobodyIsAnEarlierBuyerWithoutACutOff() {
    XCTAssertFalse(EarlierBuyerRule.nobody.isEarlierBuyer(OriginalDownload(build: "1.0", purchaseDate: .distantPast)))
  }

  // MARK: - Private

  private let records: [DownloadRecord] = [.notRead, .offline, .unverified, .earlierBuyer, .notEarlierBuyer]
}
