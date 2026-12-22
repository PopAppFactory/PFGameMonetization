// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalAppServices
import PFGameMonetizationTesting
import XCTest

@MainActor
final class PremiumServicesTests: XCTestCase {

  func testWithoutPilotArgumentsItAsksTheAppStore() {
    let services = make([])
    XCTAssertTrue(services.store is AppStorePremiumStore)
    XCTAssertNil(services.pilotPrompt)
    XCTAssertFalse(services.exposesNodesToUITests)
    XCTAssertEqual(services.links.privacy, URL(string: "https://example.com/privacy"))
    XCTAssertNil(services.links.terms)
  }

  func testAPilotsPopupStandsTheAppStoreIn() {
    let services = make(["-PilotPopup", "offline", "-PilotUITest"])
    XCTAssertTrue(services.store is SimulatedPremiumStore)
    XCTAssertEqual(services.pilotPrompt, .card(.offline))
    XCTAssertTrue(services.exposesNodesToUITests)
  }

  func testTheWorkerRunsTheModelThePolicyIsAskedAbout() {
    let services = make(["-PilotPremium", "ended"])
    XCTAssertEqual(services.access.currentAccess, .checking)
    let root = Interactor()
    root.activate()
    services.worker.start(root)
    let settled = expectation(description: "settled")
    let watch = services.access.settledAccess().sink { access in
      XCTAssertEqual(access, .ended)
      settled.fulfill()
    }
    wait(for: [settled], timeout: 5)
    watch.cancel()
    XCTAssertEqual(services.policy.menuAppeared(access: services.access.currentAccess), .card(.ended))
    root.deactivate()
  }

  private func make(_ arguments: [String]) -> PremiumServices {
    let name = "PFGameMonetizationTests.\(UUID().uuidString)"
    addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: name) }
    return PremiumServices(
      configuration: PremiumConfiguration(infoDictionary: [
        PremiumConfiguration.Key.privacyLink: "https://example.com/privacy"
      ]),
      lifecycle: InboundAppServicesWorker(),
      keychain: KeychainPremiumStore(service: name),
      defaults: UserDefaults(suiteName: name)!,
      arguments: arguments)
  }
}
