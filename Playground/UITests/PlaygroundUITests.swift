// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import XCTest

/// Plays the playground as a family would, on the simulated store. Each test launches it with
/// `-PilotReset`, and `-PilotUITest`, which lists the named nodes as accessibility elements.
final class PlaygroundUITests: XCTestCase {

  private var app: XCUIApplication!

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  override func tearDownWithError() throws {
    app?.terminate()
    app = nil
  }

  // MARK: - A first launch

  func testAFirstLaunchWaitsThenOffersThePlansAndMonthlyBuysThroughTheGate() {
    // The menu asks 1 s after it appears; the store answers at 6 s.
    launch("-PilotOwns", "nothing", "-PilotAnswerAfter", "6")
    waitFor("premium.wait")
    waitFor("premium.wait.indicator")
    tap("premium.button.monthly", within: 10)
    enterYear("1980")
    waitForValue("subscribed", of: "playground.label.access")
    waitForGone("premium.flow")

    tap("playground.button.play")
    playTheSecondLevel()
  }

  func testAnAnswerAfter12SecondsEndsTheWaitAt10AndOffersThePlans() {
    launch("-PilotOwns", "nothing", "-PilotAnswerAfter", "12")
    waitFor("premium.wait")
    waitFor("premium.card.start", within: 13)
    XCTAssertFalse(node("premium.wait").exists)
    waitForValue("notStarted", of: "playground.label.access", within: 5)
  }

  func testAFirstLaunchOfflineOffersThePlansThenPlayShowsTheOfflineCard() {
    launch("-PilotRecord", "offline")
    waitFor("premium.card.start", within: 5)
    tap("premium.button.close")
    waitForGone("premium.flow")

    tap("playground.button.play")
    waitFor("premium.card.offline")
    tap("premium.button.ok")
    // The OK validates again and closes; the game opens on its free level.
    waitForLabel("Level 1 · free", of: "playground.label.level")
  }

  func testAnEarlierBuyerSeesNoCardAndPlaysBothLevels() {
    launch("-PilotRecord", "earlierBuyer")
    waitForValue("lifetime", of: "playground.label.access")
    expectNoCard()
    tap("playground.button.play")
    playTheSecondLevel()
  }

  func testASubscriberSeesNoCardPlaysAndManagesTheSubscriptionInSettings() {
    launch("-PilotOwns", "subscribed")
    waitForValue("subscribed", of: "playground.label.access")
    expectNoCard()

    tap("playground.button.settings")
    tap("playground.settings.manage")
    enterYear("1980")
    let alert = app.alerts["Manage subscription"]
    XCTAssertTrue(alert.waitForExistence(timeout: 5))
    alert.buttons["OK"].tap()

    tap("playground.button.play")
    playTheSecondLevel()
  }

  // MARK: - Lifetime, and the end of a subscription

  func testLifetimeFromTheStartCardIsBoughtAtOnceAndTheSecondLevelPlays() {
    launch("-PilotOwns", "nothing")
    tap("premium.button.lifetime", within: 5)
    enterYear("1980")
    waitForValue("lifetime", of: "playground.label.access")
    waitForGone("premium.flow")

    tap("playground.button.play")
    playTheSecondLevel()
  }

  func testATouchOnTheSecondLevelOnceTheSubscriptionHasLapsedBringsTheEndedCard() {
    // It lapses 40 seconds after launch: long enough to reach the second level on a slow simulator.
    launch("-PilotOwns", "subscribed", "-PilotLapseAfter", "40")
    waitForValue("subscribed", of: "playground.label.access")
    tap("playground.button.play")
    playTheSecondLevel()
    waitForValue("locked", of: "playground.label.round", within: 45)
    tap("playground.tile.2")
    waitFor("premium.card.ended")
  }

  func testTheEndedCardComesOnceALaunchAndOnPlayAndTheFreeLevelStillPlays() {
    launch("-PilotPremium", "ended")
    waitFor("premium.card.ended", within: 5)
    tap("premium.button.close")
    waitForGone("premium.flow")

    tap("playground.button.play")
    waitFor("premium.card.ended")
    tap("premium.button.close")
    waitForLabel("Level 1 · free", of: "playground.label.level")
    waitForValue("next 1", of: "playground.label.round")
    tap("playground.tile.1")
    waitForValue("next 2", of: "playground.label.round")

    tap("playground.button.back")
    waitFor("playground.button.play")
    expectNoCard()
  }

  func testTheEndedCardsGetPremiumOpensThePlans() {
    launch("-PilotPremium", "ended")
    tap("premium.button.getPremium", within: 5)
    enterYear("1980")
    waitFor("premium.card.premium")
    tap("premium.button.buyLifetime")
    waitForValue("lifetime", of: "playground.label.access")
    waitForGone("premium.flow")
  }

  // MARK: - The gate and the purchase

  func testAFailedGateAndAClosedGateBringTheCardBackAndBuyNothing() {
    launch("-PilotOwns", "nothing")
    tap("premium.button.monthly", within: 5)
    enterYear("2015")
    waitFor("premium.card.start")
    waitForGone("playground.gate")

    tap("premium.button.monthly")
    waitFor("playground.gate")
    tap("premium.button.close")
    waitFor("premium.card.start")
    waitForGone("playground.gate")
    XCTAssertEqual(node("playground.label.access").value as? String, "notStarted")
  }

  func testAPendingPurchaseShowsThePendingCard() {
    launch("-PilotOwns", "nothing", "-PilotPurchase", "pending")
    tap("premium.button.monthly", within: 5)
    enterYear("1980")
    waitFor("premium.card.pending")
    tap("premium.button.ok")
    waitForGone("premium.flow")
    XCTAssertEqual(node("playground.label.access").value as? String, "notStarted")
  }

  func testAnAccountThatHadTheFreeWeekIsOfferedNone() {
    launch("-PilotOwns", "nothing", "-PilotOffer", "used")
    waitFor("premium.card.start", within: 5)
    XCTAssertEqual(node("premium.button.monthly.terms").label, "Renews monthly")
    XCTAssertEqual(node("premium.button.lifetime.terms").label, "Pay once, keep it forever")
    XCTAssertEqual(
      node("premium.title").label, "Monetization Playground Premium: every level, every round")
  }

  // MARK: - Arabic

  func testInArabicTheCardsMirror() {
    launch("-PilotOwns", "nothing", "-AppleLanguages", "(ar)")
    let card = still("premium.card.start", within: 5)
    let close = still("premium.button.close")
    let monthly = still("premium.button.monthly")
    let lifetime = still("premium.button.lifetime")
    XCTAssertLessThan(close.frame.midX, card.frame.midX)
    XCTAssertLessThan(lifetime.frame.midX, monthly.frame.midX)
  }

  // MARK: - Private

  private func launch(_ arguments: String...) {
    app = XCUIApplication()
    app.launchArguments = ["-PilotUITest", "-PilotReset"] + arguments
    app.launch()
    waitFor("playground.button.play", within: 10)
  }

  private func node(_ name: String) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: name).firstMatch
  }

  @discardableResult
  private func waitFor(_ name: String, within timeout: TimeInterval = 5, line: UInt = #line) -> XCUIElement {
    let element = node(name)
    XCTAssertTrue(element.waitForExistence(timeout: timeout), "\(name) never showed", line: line)
    return element
  }

  private func waitForGone(_ name: String, within timeout: TimeInterval = 5, line: UInt = #line) {
    wait(for: NSPredicate(format: "exists == false"), on: node(name), within: timeout, line: line)
  }

  private func waitForValue(_ value: String, of name: String, within timeout: TimeInterval = 5, line: UInt = #line) {
    wait(for: NSPredicate(format: "value == %@", value), on: waitFor(name, line: line), within: timeout, line: line)
  }

  private func waitForLabel(_ label: String, of name: String, within timeout: TimeInterval = 5, line: UInt = #line) {
    wait(for: NSPredicate(format: "label == %@", label), on: waitFor(name, line: line), within: timeout, line: line)
  }

  private func wait(for predicate: NSPredicate, on element: XCUIElement, within timeout: TimeInterval, line: UInt) {
    let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
    let result = XCTWaiter().wait(for: [expectation], timeout: timeout)
    XCTAssertEqual(result, .completed, "\(element) never matched \(predicate)", line: line)
  }

  /// The element once it has stopped moving: the cards slide.
  private func still(_ name: String, within timeout: TimeInterval = 5, line: UInt = #line) -> XCUIElement {
    let element = waitFor(name, within: timeout, line: line)
    var last = element.frame
    for _ in 0..<20 {
      Thread.sleep(forTimeInterval: 0.15)
      let frame = element.frame
      if frame == last { break }
      last = frame
    }
    return element
  }

  /// Taps the middle of the element once it stands still. The tap goes to the scene under the
  /// overlay, which lists the nodes but takes no touch.
  private func tap(_ name: String, within timeout: TimeInterval = 5, line: UInt = #line) {
    still(name, within: timeout, line: line).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
  }

  private func enterYear(_ year: String, line: UInt = #line) {
    waitFor("playground.gate", line: line)
    for digit in year {
      tap("playground.gate.key.\(digit)", line: line)
    }
  }

  private func expectNoCard(line: UInt = #line) {
    // The menu asks 1 s after it appears.
    Thread.sleep(forTimeInterval: 2)
    XCTAssertFalse(node("premium.flow").exists, "a card showed", line: line)
  }

  private func playTheSecondLevel(line: UInt = #line) {
    tap("playground.button.level2", line: line)
    waitForValue("next 1", of: "playground.label.round", line: line)
    tap("playground.tile.1", line: line)
    waitForValue("next 2", of: "playground.label.round", line: line)
  }
}
