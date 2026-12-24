// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import PFGameMonetizationCoreTesting
import XCTest

final class PremiumRuntimeTests: XCTestCase {

  func testWithoutPilotArgumentsItAsksTheAppStore() {
    let runtime = make([])
    XCTAssertTrue(runtime.store is AppStorePremiumStore)
    XCTAssertNil(runtime.pilotPrompt)
    XCTAssertFalse(runtime.exposesNodesToUITests)
    XCTAssertEqual(runtime.links.privacy, URL(string: "https://example.com/privacy"))
  }

  func testAPilotsPopupStandsTheAppStoreIn() {
    let runtime = make(["-PilotPopup", "premium", "-PilotUITest"])
    XCTAssertTrue(runtime.store is SimulatedPremiumStore)
    XCTAssertEqual(runtime.pilotPrompt, .card(.premium))
    XCTAssertTrue(runtime.exposesNodesToUITests)
  }

  func testTheStartedModelAnswersThePolicysQuestion() {
    let runtime = make(["-PilotPremium", "ended"])
    XCTAssertEqual(runtime.access.currentAccess, .checking, "nothing is read before the start")
    runtime.model.start()
    let settled = expectation(description: "settled")
    let watch = runtime.access.settledAccess().sink { access in
      XCTAssertEqual(access, .ended)
      settled.fulfill()
    }
    wait(for: [settled], timeout: 5)
    watch.cancel()
    XCTAssertEqual(runtime.policy.menuAppeared(access: runtime.access.currentAccess), .card(.ended))
    runtime.model.stop()
  }

  private func make(_ arguments: [String]) -> PremiumRuntime {
    let name = "PFGameMonetizationTests.\(UUID().uuidString)"
    addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: name) }
    return PremiumRuntime(
      configuration: PremiumConfiguration(infoDictionary: [
        PremiumConfiguration.Key.privacyLink: "https://example.com/privacy"
      ]),
      becameActive: Empty().eraseToAnyPublisher(),
      keychain: KeychainPremiumStore(service: name),
      defaults: UserDefaults(suiteName: name)!,
      arguments: arguments)
  }
}
