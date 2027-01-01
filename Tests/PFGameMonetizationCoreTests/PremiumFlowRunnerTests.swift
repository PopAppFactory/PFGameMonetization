// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationCoreTesting
import UIKit
import XCTest

/// The runner on an output with no UI: what an app with its own cards is asked to do, in order.
final class PremiumFlowRunnerTests: XCTestCase {

  private let promptStore = InMemoryPremiumStore()
  private let clock = PremiumClockFake()
  private let output = OutputSpy()
  private var access = PremiumAccessStub(access: .checking)
  private var runner: PremiumFlowRunner!

  func testTheStartCardIsClosedAndRecorded() {
    open(.start)
    XCTAssertEqual(output.calls, ["show start"])
    runner.send(.action(.close))
    XCTAssertEqual(output.calls, ["show start", "sound", "hide", "closed"])
    XCTAssertTrue(promptStore.startCardClosed)
  }

  func testTheGateWaitsForTheCardToLeave() {
    output.holdsHides = true
    open(.start)
    runner.send(.action(.choose(.monthly)))
    XCTAssertEqual(output.calls, ["show start", "sound", "hide"])
    output.endHide()
    XCTAssertEqual(output.calls.last, "gate up")
  }

  func testPastTheGateMonthlyBuysAndTheFlowClosesAfterTheDelay() {
    open(.start)
    runner.send(.action(.choose(.monthly)))
    output.calls = []
    runner.send(.gatePassed)
    XCTAssertEqual(output.calls, ["gate down", "show start", "busy"])
    clock.advance(by: PremiumFlowRunner.cardArrival)
    XCTAssertEqual(access.calls, [.purchase(.monthly)])
    clock.advance(by: PremiumFlowMachine.closeDelay)
    XCTAssertEqual(output.calls.suffix(2), ["hide", "closed"])
  }

  func testThePurchaseWaitsForTheCardToStand() {
    access = PremiumAccessStub(access: .checking, purchaseOutcome: nil)
    open(.start)
    clock.advance(by: 60)
    runner.send(.action(.choose(.monthly)))
    runner.send(.gatePassed)
    clock.advance(by: PremiumFlowRunner.cardArrival - 0.1)
    XCTAssertEqual(output.calls.suffix(2), ["show start", "busy"])
    XCTAssertEqual(access.calls, [])
    clock.advance(by: 0.1)
    XCTAssertEqual(access.calls, [.purchase(.monthly)])
  }

  func testARestoreWaitsForTheCardToStand() {
    access.restoreEndsAtOnce = false
    open(.start)
    runner.send(.action(.restore))
    runner.send(.gatePassed)
    XCTAssertEqual(access.calls, [])
    clock.advance(by: PremiumFlowRunner.cardArrival)
    XCTAssertEqual(access.calls, [.restore])
  }

  func testACardThatStandsHoldsNothing() {
    access = PremiumAccessStub(access: .ended, purchaseOutcome: nil)
    open(.premium)
    clock.advance(by: PremiumFlowRunner.cardArrival)
    runner.send(.action(.buy(.lifetime)))
    XCTAssertEqual(access.calls, [.purchase(.lifetime)])
  }

  func testAFlowStoppedWhileTheCardArrivesBuysNothing() {
    open(.start)
    runner.send(.action(.choose(.monthly)))
    runner.send(.gatePassed)
    runner.stop()
    clock.advance(by: 60)
    XCTAssertEqual(access.calls, [])
  }

  func testARestoreDimsTheCardUntilItEnds() {
    access = PremiumAccessStub(access: .ended)
    access.restoreEndsAtOnce = false
    open(.premium)
    clock.advance(by: PremiumFlowRunner.cardArrival)
    runner.send(.action(.restore))
    XCTAssertEqual(output.calls, ["show premium", "sound", "busy"])
    access.endRestore()
    XCTAssertEqual(output.calls.last, "free")
  }

  func testNewPricesAndANewAccessReachTheCard() {
    access = PremiumAccessStub(access: .ended, prices: nil)
    open(.premium)
    access.pricesSubject.send(PremiumPrices(monthly: "$2.49", lifetime: "$14.99", monthlyOfferOpen: true))
    XCTAssertEqual(output.calls, ["show premium", "update premium"])
    access.accessSubject.send(.lifetime)
    clock.advance(by: PremiumFlowMachine.closeDelay)
    XCTAssertEqual(output.calls.suffix(2), ["hide", "closed"])
  }

  func testManageSubscriptionAsksForTheSceneOnlyPastTheGate() {
    access = PremiumAccessStub(access: .subscribed)
    open(.manageSubscription)
    XCTAssertEqual(output.calls, ["gate up"])
    runner.send(.gatePassed)
    XCTAssertEqual(output.calls, ["gate up", "gate down", "scene", "hide", "closed"])
  }

  /// The parent is still attaching the flow while it starts.
  func testWithoutAGateManageSubscriptionClosesTheFlowOnceItHasStarted() {
    access = PremiumAccessStub(access: .subscribed)
    open(.manageSubscription, hasGate: false)
    XCTAssertEqual(output.calls, ["scene"])
    clock.advance(by: 0)
    XCTAssertEqual(output.calls, ["scene", "hide", "closed"])
  }

  func testWithoutAGateAPriceIsAskedForAtOnceOnTheCardThatStands() {
    access = PremiumAccessStub(access: .notStarted, purchaseOutcome: nil)
    open(.start, hasGate: false)
    clock.advance(by: PremiumFlowRunner.cardArrival)
    runner.send(.action(.choose(.monthly)))
    XCTAssertEqual(output.calls, ["show start", "sound", "busy"])
    XCTAssertEqual(access.calls, [.purchase(.monthly)])
  }

  func testAStoppedRunnerAsksForNothing() {
    access = PremiumAccessStub(access: .ended, purchaseOutcome: nil)
    open(.premium)
    runner.send(.action(.buy(.monthly)))
    runner.stop()
    output.calls = []
    access.endPurchase(.pending)
    access.accessSubject.send(.subscribed)
    runner.send(.action(.close))
    clock.advance(by: PremiumFlowMachine.closeDelay)
    XCTAssertEqual(output.calls, [])
  }

  // MARK: - The pilot's gate

  func testThePilotPassesTheGateASecondAfterItComesUp() {
    open(.start, arguments: ["App", "-PilotGate", "pass"])
    runner.send(.action(.choose(.lifetime)))
    XCTAssertEqual(output.calls.last, "gate up")
    clock.advance(by: PremiumFlowRunner.pilotGateDelay - 0.1)
    XCTAssertEqual(output.calls.last, "gate up")
    clock.advance(by: 0.1)
    XCTAssertEqual(output.calls.suffix(3), ["gate down", "show start", "busy"])
    clock.advance(by: PremiumFlowRunner.cardArrival)
    XCTAssertEqual(access.calls, [.purchase(.lifetime)])
  }

  func testThePilotFailsEachGate() {
    open(.start, arguments: ["App", "-PilotGate", "fail"])
    for _ in 1...2 {
      output.calls = []
      runner.send(.action(.choose(.monthly)))
      clock.advance(by: PremiumFlowRunner.pilotGateDelay)
      XCTAssertEqual(output.calls, ["sound", "hide", "gate up", "gate down", "show start"])
    }
    XCTAssertEqual(access.calls, [])
  }

  func testAGateAnsweredByHandLeavesThePilotNothingToAnswer() {
    open(.start, arguments: ["App", "-PilotGate", "pass"])
    runner.send(.action(.choose(.monthly)))
    runner.send(.gateClosed)
    output.calls = []
    clock.advance(by: PremiumFlowRunner.pilotGateDelay * 2)
    XCTAssertEqual(output.calls, [])
    XCTAssertEqual(access.calls, [])
  }

  func testWithoutTheArgumentTheGateWaits() {
    open(.start)
    runner.send(.action(.choose(.monthly)))
    clock.advance(by: 60)
    XCTAssertEqual(output.calls.last, "gate up")
  }

  private func open(_ entry: PremiumFlowEntry, hasGate: Bool = true, arguments: [String] = []) {
    let machine = PremiumFlowMachine(
      entry: entry, texts: PremiumTexts(provider: PremiumTextProviderStub()),
      links: PremiumLinks(privacy: nil, terms: nil), prices: access.currentPrices, hasGate: hasGate)
    runner = PremiumFlowRunner(
      machine: machine, access: access, policy: PremiumPromptPolicy(promptStore: promptStore), clock: clock,
      arguments: arguments)
    runner.output = output
    runner.start()
  }
}

private final class OutputSpy: PremiumFlowOutput {
  var calls: [String] = []
  /// Whether a card takes its time to leave, until `endHide()`.
  var holdsHides = false
  private var completion: (() -> Void)?

  func endHide() {
    let completion = completion
    self.completion = nil
    completion?()
  }

  func showCard(_ card: PremiumCard) { calls.append("show \(card.kind)") }
  func updateCard(_ card: PremiumCard) { calls.append("update \(card.kind)") }
  func hideCard(completion: @escaping () -> Void) {
    calls.append("hide")
    if holdsHides { self.completion = completion } else { completion() }
  }
  func setBusy(_ busy: Bool) { calls.append(busy ? "busy" : "free") }
  func showGate() { calls.append("gate up") }
  func hideGate() { calls.append("gate down") }
  func playButtonSound() { calls.append("sound") }
  func openURL(_ url: URL) { calls.append("open \(url)") }
  var windowScene: UIWindowScene? {
    calls.append("scene")
    return nil
  }
  func flowDidClose() { calls.append("closed") }
}
