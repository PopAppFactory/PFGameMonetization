// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
@testable import Playground
import SpriteKit
import XCTest

@MainActor
final class MenuTests: XCTestCase {

  private var dependency: PlaygroundDependencyStub!
  private var listener: MenuListenerSpy!
  private var router: MenuRouting!

  override func tearDown() async throws {
    router?.interactable.deactivate()
    router = nil
  }

  // MARK: - The menu's appearance

  func testTheMenuAsksOneSecondAfterItAppearsAndOpensTheStartCard() {
    launch(.notStarted)
    XCTAssertNil(card)
    dependency.clock.advance(by: 0.999)
    XCTAssertNil(card)
    dependency.clock.advance(by: 0.002)
    XCTAssertEqual(card?.name, "premium.card.start")
  }

  func testWhileAccessIsCheckingTheMenuWaitsThenAsksAgain() {
    launch(.checking)
    dependency.clock.advance(by: 1)
    XCTAssertNotNil(wait)
    XCTAssertNil(card)

    dependency.access.accessSubject.send(.notStarted)
    XCTAssertNil(wait)
    XCTAssertEqual(card?.name, "premium.card.start")
  }

  func testOnceTheStartCardHasClosedTheMenuAsksNothing() {
    launch(.notStarted, startCardClosed: true)
    dependency.clock.advance(by: 1)
    XCTAssertNil(card)
    XCTAssertNil(wait)
  }

  func testTheEndedCardOpensOnTheMenu() {
    launch(.ended)
    dependency.clock.advance(by: 1)
    XCTAssertEqual(card?.name, "premium.card.ended")
  }

  func testAPilotPopupOpensAtOnce() {
    launch(.lifetime, popup: .card(.premium))
    XCTAssertEqual(card?.name, "premium.card.premium")
  }

  // MARK: - Play

  func testPlayStartsTheGameWhileAccessIsPlayable() {
    launch(.trial(endsOn: Date(timeIntervalSince1970: 1_900_000_000)))
    scene.handler?.playTapped()
    XCTAssertEqual(listener.plays, 1)
    XCTAssertNil(card)
  }

  func testPlayWhileOfflineOpensTheOfflineCardAndValidatesAgain() {
    launch(.offline, startCardClosed: true)
    scene.handler?.playTapped()
    XCTAssertEqual(card?.name, "premium.card.offline")
    XCTAssertEqual(dependency.revalidations, 1)
    XCTAssertEqual(listener.plays, 0)
  }

  func testACardThatPlayOpenedLeadsIntoTheGameOnceItCloses() {
    launch(.ended)
    scene.handler?.playTapped()
    XCTAssertEqual(card?.name, "premium.card.ended")
    closeFlow()
    XCTAssertNil(card)
    XCTAssertEqual(listener.plays, 1)
  }

  func testTheCardTheMenuOpensOnItsOwnLeavesTheMenuUp() {
    launch(.notStarted)
    dependency.clock.advance(by: 1)
    XCTAssertEqual(card?.name, "premium.card.start")
    closeFlow()
    XCTAssertNil(card)
    XCTAssertEqual(listener.plays, 0)
  }

  func testPlayWhileCheckingWaitsThenStartsTheGameOnPlayableAccess() {
    launch(.checking, startCardClosed: true)
    scene.handler?.playTapped()
    XCTAssertNotNil(wait)
    XCTAssertEqual(listener.plays, 0)

    scene.handler?.playTapped()
    XCTAssertEqual(listener.plays, 0, "The wait takes Play")

    dependency.access.accessSubject.send(.lifetime)
    XCTAssertNil(wait)
    XCTAssertEqual(listener.plays, 1)
  }

  func testPlayWhileTheFreeWeekHasEndedOpensTheEndedCard() {
    launch(.ended)
    dependency.clock.advance(by: 1)
    closeFlow()
    scene.handler?.playTapped()
    XCTAssertEqual(card?.name, "premium.card.ended")
    XCTAssertEqual(listener.plays, 0)
  }

  // MARK: - Settings

  func testNoCardOpensOverSettings() {
    launch(.notStarted)
    scene.handler?.settingsTapped()
    XCTAssertNotNil(scene.popupLayer.childNode(withName: "playground.settings"))
    dependency.clock.advance(by: 1)
    XCTAssertNil(card)
  }

  func testManageSubscriptionInSettingsClosesThemAndOpensTheFlow() {
    launch(.subscribed)
    scene.handler?.settingsTapped()
    (router.interactable as? SettingsListener)?.settingsWantsManageSubscription()
    XCTAssertNil(scene.popupLayer.childNode(withName: "playground.settings"))
    XCTAssertNotNil(scene.popupLayer.childNode(withName: "premium.flow"))
  }

  // MARK: - Private

  private var scene: MenuScene { router.scene as! MenuScene }
  private var card: SKNode? { (scene.popupLayer.childNode(withName: "premium.flow") as? PremiumFlowNode)?.cardNode }
  private var wait: SKNode? { scene.popupLayer.childNode(withName: "premium.wait") }

  private func closeFlow() {
    (router.interactable as? PremiumFlowListener)?.premiumFlowDidClose()
  }

  private func launch(_ access: PremiumAccess, startCardClosed: Bool = false, popup: PremiumPrompt? = nil) {
    dependency = PlaygroundDependencyStub(access: access, pilotPrompt: popup)
    if startCardClosed { dependency.promptStore.setStartCardClosed() }
    listener = MenuListenerSpy()
    router = MenuBuilder(dependency: dependency).build(withListener: listener)
    router.load()
    router.interactable.activate()
  }
}
