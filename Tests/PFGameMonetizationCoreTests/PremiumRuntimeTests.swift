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
    XCTAssertEqual(runtime.links.privacy, URL(string: "https://example.com/privacy"))
  }

  func testAPilotsPopupStandsTheAppStoreIn() {
    let runtime = make(["-PilotPopup", "premium"])
    XCTAssertTrue(runtime.store is SimulatedPremiumStore)
    XCTAssertEqual(runtime.pilotPrompt, .card(.premium))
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

  // MARK: - The pilot's label

  @MainActor
  func testThePilotNamesTheAccessInTheKeyWindow() throws {
    let runtime = make(["-PilotPremium", "ended", "-PilotShowAccess"])
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 300))
    window.isHidden = false
    NotificationCenter.default.post(name: UIWindow.didBecomeKeyNotification, object: window)
    XCTAssertEqual(try label(in: window, saying: "checking").accessibilityLabel, "Premium access")
    runtime.model.start()
    let label = try label(in: window, saying: "ended")
    XCTAssertTrue(label.isAccessibilityElement)
    XCTAssertFalse(label.isUserInteractionEnabled, "a touch goes to the app")

    let next = UIWindow(frame: window.frame)
    next.isHidden = false
    NotificationCenter.default.post(name: UIWindow.didBecomeKeyNotification, object: next)
    XCTAssertIdentical(try self.label(in: next, saying: "ended"), label, "one label, in the window on top")
    runtime.model.stop()
  }

  @MainActor
  func testWithoutTheArgumentNoLabelShows() {
    let runtime = make(["-PilotPremium", "ended"])
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 300))
    NotificationCenter.default.post(name: UIWindow.didBecomeKeyNotification, object: window)
    RunLoop.main.run(until: Date().addingTimeInterval(0.1))
    XCTAssertNil(find(in: window))
    withExtendedLifetime(runtime) {}
  }

  @MainActor
  private func find(in window: UIWindow) -> UIView? {
    window.subviews.first { $0.accessibilityIdentifier == PremiumIdentifier.access }
  }

  @MainActor
  private func label(in window: UIWindow, saying access: String) throws -> UIView {
    let deadline = Date().addingTimeInterval(5)
    while find(in: window)?.accessibilityValue != access, Date() < deadline {
      RunLoop.main.run(until: Date().addingTimeInterval(0.02))
    }
    let label = try XCTUnwrap(find(in: window))
    XCTAssertEqual(label.accessibilityValue, access)
    return label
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
