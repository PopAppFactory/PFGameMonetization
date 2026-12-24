// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationCore
import XCTest

final class PremiumPromptPolicyTests: XCTestCase {

  private let trial = PremiumAccess.trial(endsOn: Date(timeIntervalSince1970: 1_800_000_000))

  func testTheMenuWaitsOnAFirstLaunchWhileChecking() {
    let policy = PremiumPromptPolicy(promptStore: InMemoryPremiumStore())
    XCTAssertEqual(policy.menuAppeared(access: .checking), .wait)
  }

  func testTheMenuOffersThePlansOnAFirstLaunch() {
    for access in [PremiumAccess.offline, .unverified, .notStarted] {
      let policy = PremiumPromptPolicy(promptStore: InMemoryPremiumStore())
      XCTAssertEqual(policy.menuAppeared(access: access), .card(.start), "\(access)")
    }
  }

  func testAFirstLaunchThatSettlesToPlayRecordsTheStartCardAsClosed() {
    for access in [trial, .subscribed, .lifetime] {
      let store = InMemoryPremiumStore()
      let policy = PremiumPromptPolicy(promptStore: store)
      XCTAssertNil(policy.menuAppeared(access: access), "\(access)")
      XCTAssertTrue(store.startCardClosed, "\(access)")

      let nextLaunch = PremiumPromptPolicy(promptStore: store)
      XCTAssertNil(nextLaunch.menuAppeared(access: .checking), "the next launch does not wait")
      XCTAssertNil(nextLaunch.menuAppeared(access: .notStarted))
    }
  }

  func testTheStartCardIsOfferedUntilItCloses() {
    let store = InMemoryPremiumStore()
    XCTAssertEqual(PremiumPromptPolicy(promptStore: store).menuAppeared(access: .notStarted), .card(.start))
    XCTAssertEqual(PremiumPromptPolicy(promptStore: store).menuAppeared(access: .notStarted), .card(.start))

    let policy = PremiumPromptPolicy(promptStore: store)
    policy.startCardClosed()

    XCTAssertTrue(store.startCardClosed)
    XCTAssertNil(PremiumPromptPolicy(promptStore: store).menuAppeared(access: .notStarted))
  }

  func testTheEndedCardShowsOnceALaunchAndAgainInANewPolicy() {
    let store = InMemoryPremiumStore(startCardClosed: true)
    let policy = PremiumPromptPolicy(promptStore: store)
    XCTAssertEqual(policy.menuAppeared(access: .ended), .card(.ended))
    XCTAssertNil(policy.menuAppeared(access: .ended))
    XCTAssertEqual(PremiumPromptPolicy(promptStore: store).menuAppeared(access: .ended), .card(.ended))
  }

  func testTheMenuDoesNotBringUpTheEndedCardThatPlayHasShown() {
    let store = InMemoryPremiumStore(startCardClosed: true)
    let policy = PremiumPromptPolicy(promptStore: store)
    XCTAssertEqual(policy.playPressed(access: .ended), .card(.ended))
    XCTAssertNil(policy.menuAppeared(access: .ended))
    XCTAssertEqual(policy.playPressed(access: .ended), .card(.ended), "Play still shows it")
    XCTAssertEqual(PremiumPromptPolicy(promptStore: store).menuAppeared(access: .ended), .card(.ended))
  }

  func testACheckingThatSettlesToEndedWhileTheMenuIsUpShowsTheCard() {
    let policy = PremiumPromptPolicy(promptStore: InMemoryPremiumStore(startCardClosed: true))
    XCTAssertNil(policy.menuAppeared(access: .checking))
    XCTAssertEqual(policy.menuAppeared(access: .ended), .card(.ended))
  }

  func testTheMenuAsksNothingOnceTheStartCardHasClosed() {
    let policy = PremiumPromptPolicy(promptStore: InMemoryPremiumStore(startCardClosed: true))
    for access in [PremiumAccess.checking, .offline, .unverified, .notStarted, trial, .subscribed, .lifetime] {
      XCTAssertNil(policy.menuAppeared(access: access), "\(access)")
    }
  }

  func testPlayAnswersEachAccess() {
    var revalidations = 0
    let policy = PremiumPromptPolicy(promptStore: InMemoryPremiumStore()) { revalidations += 1 }
    XCTAssertNil(policy.playPressed(access: trial))
    XCTAssertNil(policy.playPressed(access: .subscribed))
    XCTAssertNil(policy.playPressed(access: .lifetime))
    XCTAssertEqual(revalidations, 0)

    XCTAssertEqual(policy.playPressed(access: .notStarted), .card(.start))
    XCTAssertEqual(policy.playPressed(access: .ended), .card(.ended))
    XCTAssertEqual(policy.playPressed(access: .ended), .card(.ended), "Play shows it each time")
    XCTAssertEqual(revalidations, 0)

    XCTAssertEqual(policy.playPressed(access: .checking), .wait)
    XCTAssertEqual(policy.playPressed(access: .offline), .card(.offline))
    XCTAssertEqual(policy.playPressed(access: .unverified), .card(.start))
    XCTAssertEqual(revalidations, 3)
  }
}
