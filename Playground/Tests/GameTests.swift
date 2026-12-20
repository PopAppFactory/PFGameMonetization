// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
@testable import Playground
import SpriteKit
import XCTest

@MainActor
final class GameTests: XCTestCase {

  private var dependency: PlaygroundDependencyStub!
  private var listener: GameListenerSpy!
  private var router: GameRouting!

  override func tearDown() async throws {
    router?.interactable.deactivate()
    router = nil
  }

  // MARK: - A round

  func testARoundTakesItsTilesInOrder() {
    var round = GameRound(count: 3)
    XCTAssertFalse(round.tap(2))
    XCTAssertTrue(round.tap(1))
    XCTAssertTrue(round.isDone(1))
    XCTAssertFalse(round.isDone(2))
    XCTAssertFalse(round.tap(1))
    XCTAssertTrue(round.tap(2))
    XCTAssertFalse(round.isFinished)
    XCTAssertTrue(round.tap(3))
    XCTAssertTrue(round.isFinished)
    XCTAssertFalse(round.tap(4))
  }

  // MARK: - The free level

  func testTheFreeLevelPlaysWithoutPremium() {
    launch(.ended)
    tap(1)
    XCTAssertEqual(interactor.round.next, 2)
    XCTAssertNil(flow)
    XCTAssertEqual(roundLabel?.accessibilityValue, "next 2")
  }

  func testAFinishedRoundStartsAgainAfterItsDelay() {
    launch(.notStarted)
    for number in 1...6 { tap(number) }
    XCTAssertTrue(interactor.round.isFinished)
    XCTAssertEqual(roundLabel?.accessibilityValue, "finished")
    dependency.clock.advance(by: GameInteractor.nextRoundDelay)
    XCTAssertEqual(interactor.round, GameRound())
  }

  // MARK: - The Premium level

  func testThePremiumLevelTakesNoTileWithoutPremiumAndOpensTheCardPlayWould() {
    launch(.ended)
    scene.handler?.levelTapped(.premium)
    XCTAssertEqual(roundLabel?.accessibilityValue, "locked")
    tap(1)
    XCTAssertEqual(interactor.round.next, 1)
    XCTAssertEqual(card?.name, "premium.card.ended")

    tap(1)
    XCTAssertEqual(interactor.round.next, 1, "No tile counts while the card is up")
  }

  func testThePremiumLevelOpensTheStartCardBeforeTheFreeWeek() {
    launch(.notStarted)
    scene.handler?.levelTapped(.premium)
    tap(1)
    XCTAssertEqual(card?.name, "premium.card.start")
  }

  func testThePremiumLevelWaitsWhileCheckingThenPlays() {
    launch(.checking)
    scene.handler?.levelTapped(.premium)
    tap(1)
    XCTAssertNotNil(wait)
    XCTAssertEqual(interactor.round.next, 1)

    dependency.access.accessSubject.send(.subscribed)
    XCTAssertNil(wait)
    XCTAssertNil(flow)
    XCTAssertEqual(roundLabel?.accessibilityValue, "next 1")
    tap(1)
    XCTAssertEqual(interactor.round.next, 2)
  }

  func testThePremiumLevelUnlocksWhenAccessBecomesPlayable() {
    launch(.notStarted)
    scene.handler?.levelTapped(.premium)
    dependency.access.accessSubject.send(.lifetime)
    XCTAssertEqual(roundLabel?.accessibilityValue, "next 1")
    tap(1)
    XCTAssertEqual(interactor.round.next, 2)
  }

  func testBackAsksForTheMenu() {
    launch(.lifetime)
    scene.handler?.backTapped()
    XCTAssertEqual(listener.menus, 1)
  }

  // MARK: - Private

  private var scene: GameScene { router.scene as! GameScene }
  private var interactor: GameInteractor { router.interactable as! GameInteractor }
  private var flow: PremiumFlowNode? { scene.popupLayer.childNode(withName: "premium.flow") as? PremiumFlowNode }
  private var card: SKNode? { flow?.cardNode }
  private var wait: SKNode? { scene.popupLayer.childNode(withName: "premium.wait") }
  private var roundLabel: SKNode? { scene.childNode(withName: "playground.label.round") }

  private func launch(_ access: PremiumAccess) {
    dependency = PlaygroundDependencyStub(access: access)
    listener = GameListenerSpy()
    router = GameBuilder(dependency: dependency).build(withListener: listener)
    router.load()
    router.interactable.activate()
  }

  private func tap(_ number: Int) {
    scene.handler?.tileTapped(number)
  }
}
