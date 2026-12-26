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
    XCTAssertNil(pilot.lapseAfter)
    XCTAssertNil(pilot.forcedDeviceStore())
    XCTAssertNil(pilot.gateAnswer)
    XCTAssertFalse(pilot.showsAccess)
    XCTAssertEqual(pilot.storeAnswers, SimulatedPremiumStore.Answers())
  }

  func testItReadsTheEndToEndArguments() {
    let pilot = PremiumPilot(arguments: [
      "App", "-PilotReset", "-PilotRecord", "offline", "-PilotOwns", "lapsed",
      "-PilotAnswerAfter", "12", "-PilotLapseAfter", "5", "-PilotOffer", "used", "-PilotPurchase", "pending",
    ])
    XCTAssertTrue(pilot.simulatesStore)
    XCTAssertTrue(pilot.resetsDevice)
    XCTAssertEqual(pilot.lapseAfter, 5)
    XCTAssertEqual(
      pilot.storeAnswers,
      SimulatedPremiumStore.Answers(
        outcome: .pending, record: .offline, ownership: .lapsed, monthlyOfferOpen: false, delay: 12, lapseAfter: 5))
  }

  func testEachArgumentThatSetsAnAnswerSimulatesTheStore() {
    for arguments in [["-PilotLapseAfter", "5"], ["-PilotAnswerAfter", "5"], ["-PilotOffer", "used"], ["-PilotOwns", "nothing"]] {
      XCTAssertTrue(PremiumPilot(arguments: arguments).simulatesStore, "\(arguments)")
    }
    XCTAssertFalse(PremiumPilot(arguments: ["-PilotReset"]).simulatesStore)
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

  func testTheGatesAnswerAndTheAccessLabelLeaveTheStoreAlone() {
    let pilot = PremiumPilot(arguments: ["App", "-PilotGate", "pass", "-PilotShowAccess"])
    XCTAssertEqual(pilot.gateAnswer, .pass)
    XCTAssertTrue(pilot.showsAccess)
    XCTAssertFalse(pilot.simulatesStore, "a StoreKit test session keeps answering")
    XCTAssertEqual(PremiumPilot(arguments: ["-PilotGate", "fail"]).gateAnswer, .fail)
    XCTAssertNil(PremiumPilot(arguments: ["-PilotGate", "maybe"]).gateAnswer)
    XCTAssertNil(PremiumPilot(arguments: ["-PilotGate"]).gateAnswer)
  }

  func testAForcedAccessComesOutOfTheModelAsForced() {
    for forced in PremiumPilot.ForcedAccess.allCases {
      let pilot = PremiumPilot(arguments: ["-PilotPremium", forced.rawValue])
      XCTAssertTrue(pilot.simulatesStore)
      let device = pilot.forcedDeviceStore()!
      let store = SimulatedPremiumStore(answers: pilot.storeAnswers, scheduler: .immediate)
      let model = PremiumAccessModel(
        store: store, promptStore: device, clock: SchedulerPremiumClock(scheduler: .immediate),
        becameActive: Empty().eraseToAnyPublisher())
      model.start()
      let expected: PremiumAccess = switch forced {
      case .checking: .checking
      case .offline: .offline
      case .unverified: .unverified
      case .notStarted: .notStarted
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
