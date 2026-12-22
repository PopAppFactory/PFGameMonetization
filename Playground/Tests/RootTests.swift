// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import PFGameMonetizationSpriteKitRIBs
@testable import Playground
import XCTest

@MainActor
final class RootTests: XCTestCase {

  func testWithoutPilotArgumentsTheAppUsesTheAppStore() {
    let component = RootComponent(arguments: [], defaults: .forTest())
    XCTAssertTrue(component.premium.store is AppStorePremiumStore)
    XCTAssertNil(component.pilotPrompt)
    XCTAssertEqual(component.premium.configuration.problems, [])
    XCTAssertEqual(component.premium.configuration.monthlyProductID, "com.example.pfgamemonetization.monthly")
    XCTAssertEqual(component.premium.configuration.lifetimeProductID, "com.example.pfgamemonetization.lifetime")
  }

  func testAPilotArgumentSimulatesTheStore() {
    let component = RootComponent(arguments: ["-PilotPurchase", "pending"], defaults: .forTest())
    XCTAssertTrue(component.premium.store is SimulatedPremiumStore)
  }

  func testAPilotPopupSimulatesTheStore() {
    let component = RootComponent(arguments: ["-PilotPopup", "offline"], defaults: .forTest())
    XCTAssertEqual(component.pilotPrompt, .card(.offline))
    XCTAssertTrue(component.premium.store is SimulatedPremiumStore)
  }

  func testTheModelSettlesOnTheSimulatedStoresAnswer() {
    let component = RootComponent(
      arguments: ["-PilotReset", "-PilotPremium", "lifetime"], defaults: .forTest())
    let scope = Interactor()
    component.premium.worker.start(scope)
    scope.activate()
    let settled = expectation(description: "settled")
    let watch = component.premiumAccess.settledAccess()
      .sink { access in
        XCTAssertEqual(access, .lifetime)
        settled.fulfill()
      }
    wait(for: [settled], timeout: 5)
    watch.cancel()
    scope.deactivate()
  }

  func testTheSkinFollowsSettings() {
    let component = RootComponent(arguments: [], defaults: .forTest())
    XCTAssertTrue(component.premiumSkin is PlaygroundSkin)
    component.settings.usesPlainSkin = true
    XCTAssertFalse(component.premiumSkin is PlaygroundSkin)
  }
}
