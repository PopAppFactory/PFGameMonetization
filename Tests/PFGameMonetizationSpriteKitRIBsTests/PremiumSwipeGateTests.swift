// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs
import ModaalSpriteKitSupport
@testable import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import XCTest

/// The rule: two fingers the asked way.
final class PremiumTwoFingerSwipeTests: XCTestCase {

  func testTwoFingersTheAskedWayPass() {
    for (direction, end) in [
      (PremiumSwipeDirection.up, CGPoint(x: 0, y: 60)), (.down, CGPoint(x: 0, y: -60)),
      (.left, CGPoint(x: -60, y: 0)), (.right, CGPoint(x: 60, y: 0)),
    ] {
      var swipe = PremiumTwoFingerSwipe<Int>(direction: direction)
      swipe.began(1, at: .zero)
      swipe.began(2, at: CGPoint(x: 0, y: 200))
      XCTAssertNil(swipe.moved([1: end]), "\(direction): one finger has yet to follow")
      XCTAssertEqual(swipe.moved([2: CGPoint(x: end.x, y: end.y + 200)]), .passed, "\(direction)")
      XCTAssertNil(swipe.ended([1, 2]), "lifting after the swipe answers nothing")
    }
  }

  func testOneFingerNeverPasses() {
    var swipe = PremiumTwoFingerSwipe<Int>(direction: .right)
    swipe.began(1, at: .zero)
    XCTAssertNil(swipe.moved([1: CGPoint(x: 500, y: 0)]))
    XCTAssertEqual(swipe.ended([1]), .failed)
  }

  func testAThirdFingerBlocksTheSwipe() {
    var swipe = PremiumTwoFingerSwipe<Int>(direction: .right)
    for finger in 1...3 { swipe.began(finger, at: .zero) }
    XCTAssertNil(swipe.moved([1: CGPoint(x: 90, y: 0), 2: CGPoint(x: 90, y: 0), 3: CGPoint(x: 90, y: 0)]))
  }

  func testTheWrongWayFailsOnceAFingerLifts() {
    var swipe = PremiumTwoFingerSwipe<Int>(direction: .up)
    swipe.began(1, at: .zero)
    swipe.began(2, at: .zero)
    XCTAssertNil(swipe.moved([1: CGPoint(x: 0, y: -90), 2: CGPoint(x: 0, y: -90)]))
    XCTAssertEqual(swipe.ended([1]), .failed)
    XCTAssertNil(swipe.ended([2]), "the gate answers once")
  }

  func testAShortSwipeFails() {
    var swipe = PremiumTwoFingerSwipe<Int>(direction: .right)
    swipe.began(1, at: .zero)
    swipe.began(2, at: .zero)
    XCTAssertNil(swipe.moved([1: CGPoint(x: 90, y: 0), 2: CGPoint(x: 49, y: 0)]))
    XCTAssertEqual(swipe.ended([1, 2]), .failed)
  }

  func testATouchTheSystemTakesAwayAnswersNothing() {
    var swipe = PremiumTwoFingerSwipe<Int>(direction: .right)
    swipe.began(1, at: .zero)
    XCTAssertTrue(swipe.isTouched)
    swipe.cancelled([1])
    XCTAssertFalse(swipe.isTouched)
    XCTAssertNil(swipe.ended([1]))
    swipe.began(2, at: .zero)
    swipe.began(3, at: .zero)
    XCTAssertEqual(swipe.moved([2: CGPoint(x: 60, y: 0), 3: CGPoint(x: 60, y: 0)]), .passed)
  }
}

/// The gate on a scene: what a touch, a gesture of VoiceOver's and five seconds without either tell
/// the flow.
@MainActor
final class PremiumSwipeGateTests: XCTestCase {

  // MARK: - Touches

  /// Both fingers reach the gate through the scene, over the card that is under it.
  func testTheSwipePassesOnceTheGateHasGone() throws {
    let stage = try Stage(asks: .up)
    let fingers = [CGPoint(x: 60, y: 350), CGPoint(x: 600, y: 300)].map { FakeTouch(at: $0, in: stage.view) }
    stage.view.touchesBegan(Set(fingers), with: nil)
    fingers.forEach { $0.point.y -= 80 }
    stage.view.touchesMoved(Set(fingers), with: nil)
    XCTAssertEqual(stage.skin.sounds, 1)
    XCTAssertNil(stage.gate.shield.parent, "the gate takes no more touches")
    XCTAssertEqual(stage.listener.answers, [], "the flow takes the gate away at once, so it is told last")
    stage.finishSlides()
    XCTAssertEqual(stage.listener.answers, ["pass"])
    stage.view.touchesEnded(Set(fingers), with: nil)
    XCTAssertEqual(stage.listener.answers, ["pass"])
  }

  func testAFingerThatLiftsWithoutTheSwipeFails() throws {
    let stage = try Stage(asks: .up)
    let finger = FakeTouch(at: CGPoint(x: 300, y: 200), in: stage.view)
    stage.view.touchesBegan([finger], with: nil)
    stage.view.touchesEnded([finger], with: nil)
    stage.finishSlides()
    XCTAssertEqual(stage.listener.answers, ["fail"])
    XCTAssertEqual(stage.skin.sounds, 0)
  }

  func testTheCloseIconLiesOverTheShieldAndCloses() throws {
    let stage = try Stage(asks: .left)
    let icon = try XCTUnwrap(stage.gate.closeButton)
    let finger = FakeTouch(on: icon, in: stage.view)
    stage.view.touchesBegan([finger], with: nil)
    XCTAssertEqual(icon.state, .highlighted)
    stage.view.touchesEnded([finger], with: nil)
    stage.finishSlides()
    XCTAssertEqual(stage.listener.answers, ["close"])
  }

  // MARK: - The time

  func testFiveSecondsWithoutAFingerClose() throws {
    let stage = try Stage(asks: .left)
    stage.clock.advance(by: 5.2)
    stage.finishSlides()
    XCTAssertEqual(stage.listener.answers, [], "counted from when the card stands")
    stage.clock.advance(by: 0.2)
    stage.finishSlides()
    XCTAssertEqual(stage.listener.answers, ["close"])
  }

  func testAFingerStopsTheFiveSeconds() throws {
    let stage = try Stage(asks: .left)
    stage.clock.advance(by: 4)
    let finger = FakeTouch(at: CGPoint(x: 300, y: 200), in: stage.view)
    stage.view.touchesBegan([finger], with: nil)
    stage.clock.advance(by: 60)
    XCTAssertNotNil(stage.gate.shield.parent)
    // The system takes the finger away: nobody answered, and nobody is there.
    stage.view.touchesCancelled([finger], with: nil)
    stage.clock.advance(by: 4.9)
    XCTAssertNotNil(stage.gate.shield.parent)
    stage.clock.advance(by: 0.2)
    stage.finishSlides()
    XCTAssertEqual(stage.listener.answers, ["close"])
  }

  /// Five seconds are too short to hear the gate out and answer it.
  func testTheGateWaitsWhileAnAssistiveTechnologyIsOn() {
    let skin = SkinSpy(), clock = PremiumClockFake(), listener = ListenerSpy()
    let node = makeNode(.right, skin: skin)
    let interactor = PremiumSwipeGateInteractor(presenter: node, clock: clock, skin: skin, isAssisted: { true })
    interactor.listener = listener
    interactor.activate()
    clock.advance(by: 600)
    XCTAssertEqual(listener.answers, [])
    node.swiped?.invoke(.passed)
    XCTAssertEqual(listener.answers, ["pass"])
    node.swiped?.invoke(.failed)
    node.closed?.invoke()
    XCTAssertEqual(listener.answers, ["pass"], "one gate answers once")
  }

  // MARK: - The card

  func testEachGateAsksARandomWay() {
    let dependency = GateDependency()
    let listener = ListenerSpy()
    let builder = PremiumSwipeGateBuilder(dependency: dependency)
    let asked = (0..<200).compactMap { _ in
      (builder.build(withListener: listener).node.skNode as? PremiumSwipeGateNode)?.direction
    }
    XCTAssertEqual(asked.count, 200)
    XCTAssertEqual(Set(asked).count, 4)
  }

  func testTheArtPointsTheWayTheGateAsks() throws {
    for direction in PremiumSwipeDirection.allCases {
      var drawn: [PremiumSwipeDirection] = []
      let gate = makeNode(direction, art: { way, height in
        drawn.append(way)
        return SKSpriteNode(color: .orange, size: CGSize(width: height, height: height))
      })
      gate.layout(with: TestScreen.iPhone.metrics)
      XCTAssertEqual(Set(drawn), [direction])
      let art = try XCTUnwrap(gate.artNode), title = try XCTUnwrap(gate.titleLabel), text = try XCTUnwrap(gate.textLabel)
      XCTAssertGreaterThan(art.position.y, title.position.y)
      XCTAssertGreaterThan(title.position.y, text.position.y)
    }
    XCTAssertEqual(PremiumSwipeDirection.allCases.map { Int(($0.angle * 180 / .pi).rounded()) }, [90, -90, 180, 0])
  }

  /// Two rows that point up are as tall as they are long to the side.
  func testTallerArtMakesATallerCard() throws {
    let low = makeNode(.right, art: { _, height in
      SKSpriteNode(color: .orange, size: CGSize(width: height * 2, height: height))
    })
    let tall = makeNode(.up, art: { _, height in
      SKSpriteNode(color: .orange, size: CGSize(width: height, height: height * 2))
    })
    [low, tall].forEach { $0.layout(with: TestScreen.iPhone.metrics) }
    XCTAssertEqual(tall.cardSize.height - low.cardSize.height, try XCTUnwrap(low.layout).artHeight, accuracy: 1)
  }

  func testTheGateFitsEveryScreen() {
    for screen in TestScreen.allCases {
      let gate = makeNode(.down)
      gate.layout(with: screen.metrics)
      let frame = CGRect(
        x: gate.cardCentre.x - gate.cardSize.width / 2, y: gate.cardCentre.y - gate.cardSize.height / 2,
        width: gate.cardSize.width, height: gate.cardSize.height)
      XCTAssertTrue(screen.metrics.safeArea.contains(frame), "\(screen)")
    }
  }

  // MARK: - VoiceOver, Switch Control and Voice Control

  /// VoiceOver keeps two fingers for itself, so it asks for three.
  func testVoiceOverAsksForThreeFingers() {
    var isVoiceOverRunning = false
    let gate = makeNode(.left, isVoiceOverRunning: { isVoiceOverRunning })
    gate.layout(with: TestScreen.iPhone.metrics)
    XCTAssertEqual(gate.textLabel?.accessibilityLabel, "left, 2 fingers")
    isVoiceOverRunning = true
    XCTAssertEqual(gate.textLabel?.accessibilityLabel, "left, 3 fingers")
    XCTAssertEqual(gate.titleLabel?.accessibilityLabel, "Parents zone")
    XCTAssertEqual(gate.titleLabel?.accessibilityHint, "left, 3 fingers")
    XCTAssertEqual(gate.titleLabel?.accessibilityIdentifier, "gate.title")
    XCTAssertEqual(gate.textLabel?.accessibilityIdentifier, "gate.text")
    XCTAssertEqual(gate.readingOrder, [gate.titleLabel, gate.textLabel])
  }

  /// iOS asks for the scroll that brings what is further down when three fingers go up.
  func testThreeFingersAnswerAsTwoDo() {
    for (scroll, way) in [
      (UIAccessibilityScrollDirection.down, PremiumSwipeDirection.up), (.up, .down), (.right, .left), (.left, .right),
    ] {
      for asked in PremiumSwipeDirection.allCases {
        let (gate, answers) = makeAnsweringNode(asked)
        XCTAssertTrue(gate.accessibilityScroll(scroll))
        XCTAssertEqual(answers(), [way == asked ? .passed : .failed], "\(asked), three fingers \(way)")
      }
    }
    let (gate, answers) = makeAnsweringNode(.up)
    XCTAssertFalse(gate.accessibilityScroll(.next))
    XCTAssertEqual(answers(), [])
  }

  func testTheActionsAreTheFourWays() throws {
    let (gate, answers) = makeAnsweringNode(.right)
    let actions = try XCTUnwrap(gate.accessibilityCustomActions)
    XCTAssertEqual(actions.map(\.name), ["Swipe up", "Swipe down", "Swipe left", "Swipe right"])
    XCTAssertEqual(actions.map { $0.actionHandler?($0) }, [true, true, true, true])
    XCTAssertEqual(answers(), [.failed, .failed, .failed, .passed])
  }

  // MARK: - Private

  private func makeNode(
    _ direction: PremiumSwipeDirection, skin: PremiumSkin = PlainPremiumSkin(),
    isVoiceOverRunning: @escaping () -> Bool = { false },
    art: @escaping (PremiumSwipeDirection, CGFloat) -> SKNode? = { _, _ in nil }
  ) -> PremiumSwipeGateNode {
    PremiumSwipeGateNode(
      direction: direction, texts: GateTexts(), skin: skin,
      appTexts: PremiumTexts(provider: PremiumTextProviderStub(language: "en")), art: art,
      isVoiceOverRunning: isVoiceOverRunning)
  }

  /// A gate, and what it has told its interactor.
  private func makeAnsweringNode(
    _ direction: PremiumSwipeDirection
  ) -> (PremiumSwipeGateNode, () -> [PremiumSwipeShield.Swipe.Answer]) {
    final class Answers { var all: [PremiumSwipeShield.Swipe.Answer] = [] }
    let answers = Answers()
    let gate = makeNode(direction)
    gate.swiped = .init { answers.all.append($0) }
    return (gate, { answers.all })
  }
}

/// A gate up over a card on a hosted scene, as the flow puts it there.
@MainActor
private final class Stage {
  let view: SKView
  let gate: PremiumSwipeGateNode
  let listener = ListenerSpy()
  var clock: PremiumClockFake { dependency.clock }
  var skin: SkinSpy { dependency.skin }

  init(asks direction: PremiumSwipeDirection) throws {
    let metrics = TestScreen.iPhone.metrics
    let scene = SKScene(size: metrics.sceneSize)
    view = SKView(frame: CGRect(origin: .zero, size: metrics.sceneSize))
    window = UIWindow(frame: view.frame)
    window.addSubview(view)
    window.isHidden = false
    view.presentScene(scene)

    let flow = PremiumFlowNode(skin: dependency.skin, isRightToLeft: false)
    scene.addChild(flow)
    flow.layout(with: metrics)
    flow.show(PremiumCard.make(
      .start, texts: PremiumTexts(provider: dependency.premiumTextProvider), prices: nil,
      links: PremiumLinks(privacy: nil, terms: nil)))

    router = PremiumSwipeGateBuilder(dependency: dependency, direction: { direction }).build(withListener: listener)
    flow.placeGate(router.node)
    flow.gateParent.addChild(router.node.skNode)
    router.interactable.activate()
    gate = try XCTUnwrap(router.node.skNode as? PremiumSwipeGateNode)
    gate.layout(with: metrics)
    gate.slideIn()
    // Where the slide ends.
    gate.card.removeAllActions()
    gate.card.position = gate.cardCentre
  }

  /// Lets the gate's slide out end now: outside the view a slide is done at once.
  func finishSlides() {
    guard gate.shield.parent == nil else { return }
    gate.removeFromParent()
    gate.slideOut()
  }

  // MARK: - Private

  private let dependency = GateDependency()
  private let window: UIWindow
  private let router: NodeRouting
}

private final class GateDependency: PremiumSwipeGateDependency {
  let skin = onMain { SkinSpy() }
  let clock = PremiumClockFake()
  var premiumSkin: PremiumSkin { skin }
  let premiumTextProvider: PremiumTextProviding = PremiumTextProviderStub(language: "en")
  let premiumSwipeGateTexts: PremiumSwipeGateTextProviding = GateTexts()
  var premiumClock: PremiumClock { clock }
}

private struct GateTexts: PremiumSwipeGateTextProviding {
  let gateTitle = "Parents zone"
  func gateText(_ direction: PremiumSwipeDirection) -> String { "\(direction), 2 fingers" }
  func spokenGateText(_ direction: PremiumSwipeDirection) -> String { "\(direction), 3 fingers" }
  func gateAction(_ direction: PremiumSwipeDirection) -> String { "Swipe \(direction)" }
}

/// Records what a gate told the flow.
private final class ListenerSpy: PremiumGateListener {
  private(set) var answers: [String] = []
  func premiumGateDidPass() { answers.append("pass") }
  func premiumGateDidFail() { answers.append("fail") }
  func premiumGateDidClose() { answers.append("close") }
}

/// A finger on `host`, where the test puts it. Sent to a hosted `SKView`'s own touch methods, it
/// reaches the topmost interactive node under it, as a real one does.
private final class FakeTouch: UITouch {
  /// In the view's points, y down.
  var point: CGPoint
  private let host: UIView

  init(at point: CGPoint, in host: UIView) {
    self.point = point
    self.host = host
    super.init()
  }

  /// On the middle of `node`, which is in the view's scene.
  convenience init(on node: SKNode, in host: SKView) {
    let scene = node.scene ?? SKScene()
    self.init(at: host.convert(scene.convert(.zero, from: node), from: scene), in: host)
  }

  override var view: UIView? { host }
  override var window: UIWindow? { host.window }
  override func location(in view: UIView?) -> CGPoint { host.convert(point, to: view) }
  override func previousLocation(in view: UIView?) -> CGPoint { location(in: view) }
}
