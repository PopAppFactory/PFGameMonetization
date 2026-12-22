// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import PFGameMonetizationCore
import XCTest

final class PremiumPilotTests: XCTestCase {

  func testWithoutArgumentsItSetsNothing() {
    let pilot = PremiumPilot(arguments: ["App"])
    XCTAssertFalse(pilot.simulatesStore)
    XCTAssertFalse(pilot.resetsDevice)
    XCTAssertFalse(pilot.exposesNodesToUITests)
    XCTAssertNil(pilot.trialLength)
    XCTAssertNil(pilot.forcedDeviceStore(now: .now))
    XCTAssertEqual(pilot.storeAnswers, SimulatedPremiumStore.Answers())
  }

  func testItReadsTheEndToEndArguments() {
    let pilot = PremiumPilot(arguments: [
      "App", "-PilotReset", "-PilotUITest", "-PilotRecord", "offline", "-PilotOwns", "lapsed",
      "-PilotAnswerAfter", "12", "-PilotWeek", "5", "-PilotOffer", "used", "-PilotPurchase", "pending",
    ])
    XCTAssertTrue(pilot.simulatesStore)
    XCTAssertTrue(pilot.resetsDevice)
    XCTAssertTrue(pilot.exposesNodesToUITests)
    XCTAssertEqual(pilot.trialLength, 5)
    XCTAssertEqual(
      pilot.storeAnswers,
      SimulatedPremiumStore.Answers(outcome: .pending, record: .offline, ownership: .lapsed, monthlyOfferOpen: false, delay: 12))
  }

  func testEachRecordAndOwnershipIsRead() {
    let records: [String: DownloadRecord] = [
      "earlierBuyer": .earlierBuyer, "notEarlierBuyer": .notEarlierBuyer, "offline": .offline, "unverified": .unverified,
    ]
    for (text, record) in records {
      XCTAssertEqual(PremiumPilot(arguments: ["-PilotRecord", text]).storeAnswers.record, record)
    }
    let owned: [String: PremiumOwnership] = ["nothing": .nothing, "lapsed": .lapsed, "subscribed": .subscribed, "lifetime": .lifetime]
    for (text, ownership) in owned {
      XCTAssertEqual(PremiumPilot(arguments: ["-PilotOwns", text]).storeAnswers.ownership, ownership)
    }
    XCTAssertEqual(PremiumPilot(arguments: ["-PilotPurchase", "cancelled"]).storeAnswers.outcome, .cancelled)
    XCTAssertEqual(PremiumPilot(arguments: ["-PilotPurchase", "failed"]).storeAnswers.outcome, .failed)
  }

  func testAPopupIsReadAndAnAppsOwnValueIsLeftToTheApp() {
    let popups: [String: PremiumPrompt] = [
      "trialStart": .card(.start), "trialEnded": .card(.ended), "premium": .card(.premium),
      "pending": .card(.pending), "offline": .card(.offline), "wait": .wait,
    ]
    for (text, popup) in popups {
      let pilot = PremiumPilot(arguments: ["-PilotPopup", text])
      XCTAssertEqual(pilot.popup, popup, text)
      XCTAssertTrue(pilot.simulatesStore, text)
    }
    let own = PremiumPilot(arguments: ["-PilotPopup", "settings"])
    XCTAssertNil(own.popup)
    XCTAssertFalse(own.simulatesStore)
  }

  func testAForcedAccessComesOutOfTheModelAsForced() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    for forced in PremiumPilot.ForcedAccess.allCases {
      let pilot = PremiumPilot(arguments: ["-PilotPremium", forced.rawValue])
      XCTAssertTrue(pilot.simulatesStore)
      let device = pilot.forcedDeviceStore(now: now)!
      let store = SimulatedPremiumStore(answers: pilot.storeAnswers, scheduler: .immediate)
      let model = PremiumAccessModel(
        store: store, trialStore: device, promptStore: device, clock: SchedulerPremiumClock(scheduler: .immediate),
        now: { now }, becameActive: Empty().eraseToAnyPublisher())
      model.start()
      let expected: PremiumAccess = switch forced {
      case .checking: .checking
      case .offline: .offline
      case .unverified: .unverified
      case .notStarted: .notStarted
      case .trial: .trial(endsOn: now.addingTimeInterval(7 * 24 * 60 * 60))
      case .ended: .ended
      case .subscribed: .subscribed
      case .lifetime: .lifetime
      }
      XCTAssertEqual(model.currentAccess, expected, forced.rawValue)
      model.stop()
    }
  }

  func testResetDeletesWhatThePackageKeeps() throws {
    let suite = "PFGameMonetizationTests.\(UUID().uuidString)"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let prompts = UserDefaultsPromptStore(defaults: defaults)
    prompts.setStartCardClosed()

    PremiumPilot(arguments: []).resetDeviceIfAsked(keychain: KeychainPremiumStore(service: suite), prompts: prompts)
    XCTAssertTrue(prompts.startCardClosed)

    PremiumPilot(arguments: ["-PilotReset"]).resetDeviceIfAsked(keychain: KeychainPremiumStore(service: suite), prompts: prompts)
    XCTAssertFalse(prompts.startCardClosed)
  }
}
