// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineRIBs
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import XCTest

@MainActor
final class PremiumFlowRIBTests: XCTestCase {

  private var dependency: FlowDependencyStub!
  private var listener: FlowListenerSpy!
  private var router: PremiumFlowRouting!
  private var flow: PremiumFlowNode!
  private var scene: SKScene!

  override func tearDown() async throws {
    if router?.interactable.isActive == true { router.interactable.deactivate() }
    dependency = nil
    listener = nil
    router = nil
    flow = nil
    scene = nil
    try await super.tearDown()
  }

  // MARK: - Opening and closing

  func testActivatingPreparesTheSkinAndShowsTheEntrysCard() {
    open(.start)
    XCTAssertEqual(dependency.skin.prepares, 1)
    XCTAssertEqual(flow.cardNode?.content.kind, .start)
    XCTAssertEqual(flow.cardNode?.name, "premium.card.start")
    XCTAssertTrue(flow.cardNode?.isShown == true)
  }

  func testClosingTheStartCardRecordsItAndTellsTheParent() {
    open(.start)
    tap(.close)
    XCTAssertEqual(dependency.skin.sounds, 1)
    XCTAssertTrue(dependency.promptStore.startCardClosed)
    XCTAssertEqual(listener.closes, 1)
    XCTAssertNil(flow.cardNode)
  }

  func testATouchOutsideTheCardClosesIt() {
    open(.ended)
    flow.cardNode?.touchEnded(at: CGPoint(x: 2, y: 2))
    XCTAssertEqual(listener.closes, 1)
  }

  func testDeactivatingReleasesTheSkin() {
    open(.start)
    router.interactable.deactivate()
    XCTAssertEqual(dependency.skin.releases, 1)
  }

  // MARK: - The gate

  func testMonthlyGoesThroughTheGateThenBuysAndClosesAfterTheDelay() {
    open(.start)
    tap(.choose(.monthly))
    XCTAssertNil(flow.cardNode, "the card slides away under the gate")
    XCTAssertEqual(dependency.gate.builds, 1)
    let gate = dependency.gate.router?.node.skNode
    XCTAssertTrue(gate?.parent === flow)
    XCTAssertEqual(gate?.zPosition, PremiumFlowNode.gateZPosition)
    XCTAssertEqual(router.children.count, 1)

    dependency.gate.pass()
    XCTAssertNil(gate?.parent)
    XCTAssertTrue(router.children.isEmpty)
    XCTAssertEqual(flow.cardNode?.content.kind, .start)
    XCTAssertEqual(dependency.access.calls, [], "the card is still on its way up")
    dependency.clock.advance(by: PremiumFlowRunner.cardArrival)
    XCTAssertEqual(dependency.access.calls, [.purchase(.monthly)])
    XCTAssertEqual(flow.cardNode?.isBusy, true, "the purchase landed; the card waits out the delay")
    XCTAssertEqual(listener.closes, 0)

    dependency.clock.advance(by: PremiumFlowMachine.closeDelay)
    XCTAssertEqual(listener.closes, 1)
    XCTAssertTrue(dependency.promptStore.startCardClosed)
  }

  func testAFailedOrClosedGateBringsTheCardBackAndBuysNothing() {
    for answer in [PremiumGateBuilderStub.fail, PremiumGateBuilderStub.close] {
      open(.start)
      tap(.choose(.lifetime))
      answer(dependency.gate)()
      XCTAssertEqual(flow.cardNode?.content.kind, .start)
      XCTAssertEqual(flow.cardNode?.isBusy, false)
      XCTAssertTrue(router.children.isEmpty)
      XCTAssertTrue(dependency.access.calls.isEmpty)
      router.interactable.deactivate()
    }
  }

  func testLifetimeOnTheStartCardIsBoughtAtOncePastTheGate() {
    open(.start)
    tap(.choose(.lifetime))
    dependency.gate.pass()
    dependency.clock.advance(by: PremiumFlowRunner.cardArrival)
    XCTAssertEqual(dependency.access.calls, [.purchase(.lifetime)])
  }

  func testARoutedGateIsBuiltOnceAndDismissingTakesItAway() {
    open(.start)
    router.routeToGate()
    router.routeToGate()
    XCTAssertEqual(dependency.gate.builds, 1)
    router.dismissGate()
    router.dismissGate()
    XCTAssertTrue(router.children.isEmpty)
    XCTAssertNil(dependency.gate.router?.node.skNode.parent)
  }

  // MARK: - Without a gate

  func testWithoutAGateThePurchaseIsAskedForOverTheCard() {
    open(.start, access: PremiumAccessStub(access: .notStarted, purchaseOutcome: nil), hasGate: false)
    let card = flow.cardNode
    tap(.choose(.lifetime))
    XCTAssertTrue(router.children.isEmpty)
    XCTAssertTrue(flow.cardNode === card)
    XCTAssertEqual(card?.isBusy, true)
    XCTAssertEqual(dependency.access.calls, [.purchase(.lifetime)])
  }

  /// A parent takes a flow down once it has attached it.
  func testWithoutAGateManageSubscriptionClosesTheFlowAfterItHasOpened() {
    dependency = FlowDependencyStub(access: PremiumAccessStub(access: .subscribed), hasGate: false)
    listener = FlowListenerSpy()
    router = PremiumFlowBuilder(dependency: dependency).build(withListener: listener, entry: .manageSubscription)
    router.load()
    router.interactable.activate()
    XCTAssertEqual(listener.closes, 0)
    dependency.clock.advance(by: 0)
    XCTAssertEqual(listener.closes, 1)
  }

  func testAGateThatIsNoneLetsEverybodyPassOnceItIsUp() {
    let listener = GateListenerSpy()
    let gate = PremiumNoGate().build(withListener: listener)
    gate.interactable.activate()
    XCTAssertEqual(listener.passes, 0)
    let passed = expectation(description: "passed")
    DispatchQueue.main.async { passed.fulfill() }
    wait(for: [passed], timeout: 1)
    XCTAssertEqual(listener.passes, 1)
    gate.interactable.deactivate()
  }

  // MARK: - Purchases, links and prices

  func testAPendingPurchaseShowsThePendingCard() {
    open(.premium, access: PremiumAccessStub(access: .ended, purchaseOutcome: .pending))
    tap(.buy(.lifetime))
    XCTAssertEqual(dependency.access.calls, [.purchase(.lifetime)])
    XCTAssertEqual(flow.cardNode?.content.kind, .pending)
    tap(.ok)
    XCTAssertEqual(listener.closes, 1)
  }

  func testWhileAPurchaseRunsTheCardWaitsAndTakesNoTouch() {
    open(.premium, access: PremiumAccessStub(access: .ended, purchaseOutcome: nil))
    tap(.buy(.monthly))
    XCTAssertEqual(flow.cardNode?.isBusy, true)
    tap(.close)
    XCTAssertEqual(listener.closes, 0)
    dependency.access.endPurchase(.cancelled)
    XCTAssertEqual(flow.cardNode?.isBusy, false)
  }

  func testALinkOnThePremiumCardOpensItsPage() {
    open(.premium, access: PremiumAccessStub(access: .ended))
    tap(.privacy)
    tap(.terms)
    XCTAssertEqual(dependency.opened, [dependency.links.privacy, dependency.links.terms].compactMap { $0 })
  }

  func testNewPricesUpdateTheCardInPlace() {
    open(.start, access: PremiumAccessStub(access: .checking, prices: nil))
    let card = flow.cardNode
    XCTAssertTrue(card?.content.buttons[0].title.contains(PremiumCard.pendingPrice) == true)
    dependency.access.pricesSubject.send(PremiumPrices(monthly: "$2.49", lifetime: "$14.99", monthlyOfferOpen: true))
    XCTAssertTrue(flow.cardNode === card)
    XCTAssertTrue(card?.content.buttons[0].title.contains("$2.49") == true)
    XCTAssertTrue(card?.content.buttons[1].title.contains("$14.99") == true)
  }

  // MARK: - Worker

  func testTheWorkerRunsTheModelWithItsScope() {
    let store = PremiumStoreFake()
    let returns = PassthroughSubject<Void, Never>()
    let worker = PremiumAccessWorker(model: PremiumAccessModel(
      store: store,
      promptStore: InMemoryPremiumStore(),
      clock: PremiumClockFake(),
      becameActive: returns.eraseToAnyPublisher()))
    let scope = Interactor()
    worker.start(scope)
    XCTAssertTrue(store.calls.isEmpty, "the scope is not active yet")
    scope.activate()
    XCTAssertEqual(store.calls, [.validate])
    returns.send(())
    XCTAssertEqual(store.calls, [.validate, .validate])
    scope.deactivate()
    returns.send(())
    XCTAssertEqual(store.calls, [.validate, .validate])
  }

  // MARK: - Private

  /// Opens the flow, and waits until its card stands.
  private func open(
    _ entry: PremiumFlowEntry, access: PremiumAccessStub = PremiumAccessStub(access: .checking), hasGate: Bool = true
  ) {
    dependency = FlowDependencyStub(access: access, hasGate: hasGate)
    listener = FlowListenerSpy()
    router = PremiumFlowBuilder(dependency: dependency).build(withListener: listener, entry: entry)
    flow = router.node.skNode as? PremiumFlowNode
    let metrics = TestScreen.iPhone.metrics
    scene = SKScene(size: metrics.sceneSize)
    scene.addChild(flow)
    flow.layout(with: metrics)
    router.load()
    router.interactable.activate()
    dependency.clock.advance(by: PremiumFlowRunner.cardArrival)
  }

  private func tap(_ action: PremiumCardAction, file: StaticString = #filePath, line: UInt = #line) {
    guard let card = flow.cardNode else {
      return XCTFail("no card is up", file: file, line: line)
    }
    if action == .close {
      card.closeButton?.action?()
    } else if let button = card.controls[action] {
      button.action?()
    } else {
      XCTFail("no control sends \(action)", file: file, line: line)
    }
  }
}

private final class GateListenerSpy: PremiumGateListener {
  var passes = 0
  func premiumGateDidPass() { passes += 1 }
  func premiumGateDidFail() {}
  func premiumGateDidClose() {}
}
