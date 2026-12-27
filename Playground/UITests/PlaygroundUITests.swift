// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import XCTest

/// Plays the playground as a family would, on the simulated store. The tests find what VoiceOver
/// finds, by identifier: under a card, the gate or the wait, nothing else. Each launches the app with
/// `-PilotReset`.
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
    // The menu asks 1 s after it appears; the store answers at 9 s.
    launch("-PilotOwns", "nothing", "-PilotAnswerAfter", "9")
    // What iOS says for its own activity indicator. Found and read in one look: on a slow simulator
    // the wait can end before a second one.
    let wait = app.descendants(matching: .any).matching(
      NSPredicate(format: "identifier == 'premium.wait' AND label == 'In progress'"))
    XCTAssertTrue(wait.firstMatch.waitForExistence(timeout: 5), "no wait that says it is in progress")
    XCTAssertFalse(node("playground.button.play").exists)
    tap("premium.button.monthly", within: 10)
    enterYear("1980")
    waitForNoCard()
    waitForValue("subscribed", of: "playground.label.access")

    tap("playground.button.play")
    playTheSecondLevel()
  }

  func testAnAnswerAfter12SecondsEndsTheWaitAt10AndOffersThePlans() {
    launch("-PilotOwns", "nothing", "-PilotAnswerAfter", "12")
    waitFor("premium.wait")
    waitFor("premium.card.start", within: 13)
    XCTAssertFalse(node("premium.wait").exists)
    tap("premium.button.close")
    waitForValue("notStarted", of: "playground.label.access", within: 5)
  }

  func testAFirstLaunchOfflineOffersThePlansThenPlayShowsTheOfflineCard() {
    launch("-PilotRecord", "offline")
    waitFor("premium.card.start", within: 5)
    tap("premium.button.close")
    waitForNoCard()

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
    waitForNoCard()
    waitForValue("lifetime", of: "playground.label.access")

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
    waitForNoCard()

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
    waitForNoCard()
    waitForValue("lifetime", of: "playground.label.access")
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
    tap("premium.button.close")
    waitForValue("notStarted", of: "playground.label.access")
  }

  func testAPendingPurchaseShowsThePendingCard() {
    launch("-PilotOwns", "nothing", "-PilotPurchase", "pending")
    tap("premium.button.monthly", within: 5)
    enterYear("1980")
    waitFor("premium.card.pending")
    tap("premium.button.ok")
    waitForNoCard()
    waitForValue("notStarted", of: "playground.label.access")
  }

  func testAnAccountThatHadTheFreeWeekIsOfferedNone() {
    launch("-PilotOwns", "nothing", "-PilotOffer", "used")
    let title = waitFor("premium.card.start", within: 5)
    XCTAssertEqual(title.label, "Monetization Playground Premium: every level, every round")
    XCTAssertEqual(node("premium.button.monthly").value as? String, "Renews monthly")
    XCTAssertEqual(node("premium.button.lifetime").value as? String, "Pay once, keep it forever")
  }

  // MARK: - What VoiceOver finds

  func testTheStartCardIsReadInOrderWithItsTermsAndNothingUnderItIs() {
    launch("-PilotOwns", "nothing")
    let title = still("premium.card.start", within: 5)
    XCTAssertEqual(title.label, "Try Monetization Playground Premium free for 7 days")
    XCTAssertEqual(title.elementType, .staticText)
    XCTAssertEqual(node("premium.text").label, "Play both levels and every round to come.")
    // The price is written as the simulator's region writes it.
    XCTAssertTrue(node("premium.button.monthly").label.hasSuffix(" / month"), node("premium.button.monthly").label)
    XCTAssertEqual(node("premium.button.monthly").value as? String, "7 days free, then renews monthly")
    XCTAssertEqual(node("premium.button.lifetime").value as? String, "Pay once, keep it forever")

    let ours = NSPredicate(format: "identifier BEGINSWITH 'premium.' OR identifier BEGINSWITH 'playground.'")
    XCTAssertEqual(
      app.descendants(matching: .any).matching(ours).allElementsBoundByIndex.map(\.identifier),
      ["premium.card.start", "premium.text", "premium.button.monthly", "premium.button.lifetime",
       "premium.link.privacy", "premium.link.terms", "premium.link.restore", "premium.button.close"])
  }

  func testATouchOnTheTermsPressesTheirButton() {
    launch("-PilotOwns", "nothing")
    let monthly = still("premium.button.monthly", within: 5)
    monthly.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap()
    waitFor("playground.gate")
  }

  // MARK: - The pilot

  func testThePilotPassesTheGateAndNamesTheAccess() {
    launch("-PilotOwns", "nothing", "-PilotGate", "pass", "-PilotShowAccess")
    waitFor("premium.card.start", within: 5)
    // Found under a card, unlike the app's own elements.
    waitForValue("notStarted", of: "premium.access")
    tap("premium.button.lifetime")
    // Not the gate itself: on a slow simulator it has answered before a test can look at it.
    waitForValue("lifetime", of: "premium.access", within: 15)
    waitForNoCard()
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
    app.launchArguments = ["-PilotReset"] + arguments
    app.launch()
    // The menu, or what has covered it since: it asks 1 s after it appears.
    let shown = app.descendants(matching: .any).matching(
      NSPredicate(format: "identifier BEGINSWITH 'playground.' OR identifier BEGINSWITH 'premium.'"))
    XCTAssertTrue(shown.firstMatch.waitForExistence(timeout: 10), "nothing showed")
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

  /// Waits until no card, gate or wait covers the screen.
  private func waitForNoCard(within timeout: TimeInterval = 5, line: UInt = #line) {
    wait(for: NSPredicate(format: "exists == false"), on: premium.firstMatch, within: timeout, line: line)
  }

  /// What of the package's is on the screen, the pilot's label apart.
  private var premium: XCUIElementQuery {
    app.descendants(matching: .any).matching(
      NSPredicate(format: "identifier BEGINSWITH 'premium.' AND identifier != 'premium.access'"))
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

  /// Taps the element once it stands still.
  private func tap(_ name: String, within timeout: TimeInterval = 5, line: UInt = #line) {
    still(name, within: timeout, line: line).tap()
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
    XCTAssertFalse(premium.firstMatch.exists, "a card showed", line: line)
  }

  private func playTheSecondLevel(line: UInt = #line) {
    tap("playground.button.level2", line: line)
    waitForValue("next 1", of: "playground.label.round", line: line)
    tap("playground.tile.1", line: line)
    waitForValue("next 2", of: "playground.label.round", line: line)
  }
}
