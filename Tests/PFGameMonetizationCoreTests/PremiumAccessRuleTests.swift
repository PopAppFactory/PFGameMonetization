// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationCore
import XCTest

final class PremiumAccessRuleTests: XCTestCase {

  private let now = Date(timeIntervalSince1970: 1_800_000_000)
  private var running: Date { now.addingTimeInterval(60) }
  private var over: Date { now.addingTimeInterval(-60) }

  func testUnreadOwnershipIsChecking() {
    for record in records {
      XCTAssertEqual(rule(nil, record, nil), .checking)
      XCTAssertEqual(rule(nil, record, running), .checking)
    }
  }

  func testLifetimeAndSubscriptionWinWhateverTheRecordAndTheWeek() {
    for record in records {
      for trialEnd in [nil, running, over] {
        XCTAssertEqual(rule(.lifetime, record, trialEnd), .lifetime)
        XCTAssertEqual(rule(.subscribed, record, trialEnd), .subscribed)
      }
    }
  }

  func testTheRecordDecidesWhenNothingIsOwned() {
    for ownership in [PremiumOwnership.nothing, .lapsed] {
      for trialEnd in [nil, running, over] {
        XCTAssertEqual(rule(ownership, .notRead, trialEnd), .checking)
        XCTAssertEqual(rule(ownership, .offline, trialEnd), .offline)
        XCTAssertEqual(rule(ownership, .unverified, trialEnd), .unverified)
        XCTAssertEqual(rule(ownership, .earlierBuyer, trialEnd), .lifetime)
      }
    }
  }

  func testTheFreeWeekDecidesOnceTheRecordIsVerified() {
    for ownership in [PremiumOwnership.nothing, .lapsed] {
      XCTAssertEqual(rule(ownership, .notEarlierBuyer, running), .trial(endsOn: running))
      XCTAssertEqual(rule(ownership, .notEarlierBuyer, over), .ended)
      XCTAssertEqual(rule(ownership, .notEarlierBuyer, now), .ended)
    }
    XCTAssertEqual(rule(.lapsed, .notEarlierBuyer, nil), .ended)
    XCTAssertEqual(rule(.nothing, .notEarlierBuyer, nil), .notStarted)
  }

  func testPlayIsOpenInTrialSubscribedAndLifetimeOnly() {
    XCTAssertTrue(PremiumAccess.trial(endsOn: now).isPlayable)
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

  private func rule(_ ownership: PremiumOwnership?, _ record: DownloadRecord, _ trialEnd: Date?) -> PremiumAccess {
    PremiumAccess.rule(ownership: ownership, record: record, trialEnd: trialEnd, now: now)
  }
}
