// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitRIBs
import ModaalSpriteKitSupport
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
@testable import Playground
import SpriteKit
import XCTest

@MainActor
final class GateTests: XCTestCase {

  /// 20 December 2026.
  private let now = Date(timeIntervalSince1970: 1_797_724_800)

  private var dependency: PlaygroundDependencyStub!
  private var listener: PremiumGateListenerSpy!
  private var router: NodeRouting!

  override func setUp() async throws {
    let dependency = PlaygroundDependencyStub(access: .notStarted)
    self.dependency = dependency
    listener = PremiumGateListenerSpy()
    let now = now
    let adapter = PlaygroundGateAdapter(builder: GateBuilder(dependency: dependency, now: { now }))
    router = adapter.build(withListener: listener)
    router.interactable.activate()
    node.layout(with: PremiumSceneMetrics(
      sceneSize: CGSize(width: 874, height: 402), safeArea: CGRect(x: 62, y: 21, width: 750, height: 381)))
  }

  override func tearDown() async throws {
    router?.interactable.deactivate()
    router = nil
  }

  // MARK: - The year rule

  func testTheGatePassesAt18OrOverInAYearThatCanBeReal() {
    XCTAssertTrue(GateInteractor.passes(year: 2008, now: now))
    XCTAssertFalse(GateInteractor.passes(year: 2009, now: now))
    XCTAssertTrue(GateInteractor.passes(year: 1906, now: now))
    XCTAssertFalse(GateInteractor.passes(year: 1905, now: now))
    XCTAssertFalse(GateInteractor.passes(year: 3000, now: now))
  }

  // MARK: - Through the adapter

  func testAnAdultsYearPassesTheGate() {
    enter([1, 9, 8, 0])
    XCTAssertEqual(listener.answers, [.pass])
    XCTAssertEqual(entry, "1 9 8 0")
  }

  func testAChildsYearFailsTheGate() {
    enter([2, 0, 1, 5])
    XCTAssertEqual(listener.answers, [.fail])
  }

  func testDeleteTakesTheLastDigitBack() {
    enter([2, 0, 1])
    node.handler?.deleteTapped()
    XCTAssertEqual(entry, "2 0 _ _")
    enter([0, 0])
    XCTAssertEqual(listener.answers, [.pass])
  }

  func testClosingTheGateTellsTheFlow() {
    node.closeTapped()
    XCTAssertEqual(listener.answers, [.close])
  }

  func testTheGateCarriesItsNames() {
    XCTAssertEqual(node.name, "playground.gate")
    XCTAssertNotNil(node.descendant(named: "playground.gate.entry"))
    for digit in 0...9 {
      XCTAssertNotNil(node.descendant(named: "playground.gate.key.\(digit)"), "\(digit)")
    }
    XCTAssertNotNil(node.descendant(named: "playground.gate.key.delete"))
  }

  func testTheKeysTypeTheYear() {
    for digit in [1, 9, 7, 0] {
      (node.descendant(named: "playground.gate.key.\(digit)") as? Button)?.action?()
    }
    XCTAssertEqual(listener.answers, [.pass])
  }

  // MARK: - Private

  private var node: GateNode { router.node as! GateNode }
  private var entry: String? { (node.descendant(named: "playground.gate.entry") as? SKLabelNode)?.text }

  private func enter(_ digits: [Int]) {
    for digit in digits { node.handler?.digitTapped(digit) }
  }
}

final class PremiumGateListenerSpy: PremiumGateListener {
  enum Answer { case pass, fail, close }
  var answers: [Answer] = []
  func premiumGateDidPass() { answers.append(.pass) }
  func premiumGateDidFail() { answers.append(.fail) }
  func premiumGateDidClose() { answers.append(.close) }
}
