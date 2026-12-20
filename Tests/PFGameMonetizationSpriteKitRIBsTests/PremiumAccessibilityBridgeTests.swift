// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import XCTest

@MainActor
final class PremiumAccessibilityBridgeTests: XCTestCase {

  private var container: UIView!
  private var view: SKView!
  private var scene: SKScene!
  private var bridge: PremiumAccessibilityBridge!

  override func setUp() async throws {
    let metrics = TestScreen.iPhone.metrics
    container = UIView(frame: CGRect(origin: .zero, size: metrics.sceneSize))
    view = SKView(frame: container.bounds)
    container.addSubview(view)
    scene = SKScene(size: metrics.sceneSize)
    scene.anchorPoint = .zero
    scene.scaleMode = .resizeFill
    bridge = PremiumAccessibilityBridge(view: view, container: container, prefixes: ["premium.", "game."])
  }

  func testTheOverlayLiesOverTheViewTakesNoTouchAndHidesTheViewsOwnElements() {
    XCTAssertFalse(bridge.overlay.isUserInteractionEnabled)
    XCTAssertTrue(view.accessibilityElementsHidden)
    XCTAssertTrue(bridge.overlay.superview === container)
    XCTAssertTrue(container.subviews.last === bridge.overlay)
    XCTAssertEqual(bridge.overlay.frame, view.frame)
  }

  func testACardListsItsControlsWithTheirNamesLabelsAndFrames() throws {
    // Out of a view the slide ends at once; the scene goes on the view after.
    let card = PremiumCardNode(card: startCard(), skin: PlainPremiumSkin(), isRightToLeft: false)
    scene.addChild(card)
    card.layout(with: TestScreen.iPhone.metrics)
    card.slideIn()
    view.presentScene(scene)

    let elements = byName(bridge.elements)
    let cardElement = try XCTUnwrap(elements["premium.card.start"])
    let height = TestScreen.iPhone.metrics.sceneSize.height
    let centre = card.cardCentre
    assertEqual(
      cardElement.accessibilityFrameInContainerSpace,
      CGRect(
        x: centre.x - card.cardSize.width / 2, y: height - centre.y - card.cardSize.height / 2,
        width: card.cardSize.width, height: card.cardSize.height))

    for name in ["premium.button.monthly", "premium.button.lifetime", "premium.button.close", "premium.link.restore"] {
      let element = try XCTUnwrap(elements[name], name)
      XCTAssertTrue(element.accessibilityTraits.contains(.button), name)
      XCTAssertFalse(element.accessibilityTraits.contains(.notEnabled), name)
      XCTAssertTrue(
        cardElement.accessibilityFrameInContainerSpace.insetBy(dx: -0.5, dy: -0.5)
          .contains(element.accessibilityFrameInContainerSpace), name)
    }
    XCTAssertEqual(elements["premium.button.monthly"]?.accessibilityLabel, card.controls[.choose(.monthly)]?.accessibilityLabel)
    let terms = try XCTUnwrap(card.termsLabels[.choose(.monthly)])
    XCTAssertEqual(elements["premium.button.monthly.terms"]?.accessibilityLabel, terms.text ?? terms.attributedText?.string)
    XCTAssertNotNil(elements["premium.button.monthly.terms"]?.accessibilityLabel)
  }

  func testABusyCardsButtonsAreNotEnabled() {
    let card = PremiumCardNode(card: startCard(), skin: PlainPremiumSkin(), isRightToLeft: false)
    scene.addChild(card)
    card.layout(with: TestScreen.iPhone.metrics)
    card.slideIn()
    card.setBusy(true)
    view.presentScene(scene)
    let monthly = byName(bridge.elements)["premium.button.monthly"]
    XCTAssertEqual(monthly?.accessibilityTraits.contains(.notEnabled), true)
  }

  func testACardOffTheScreenListsNothing() {
    let card = PremiumCardNode(card: startCard(), skin: PlainPremiumSkin(), isRightToLeft: false)
    scene.addChild(card)
    card.layout(with: TestScreen.iPhone.metrics)
    view.presentScene(scene)
    XCTAssertEqual(bridge.elements.compactMap(\.accessibilityIdentifier), [])
  }

  func testOnlyVisibleNodesWithAPrefixAreListed() {
    view.presentScene(scene)
    let label = SKLabelNode(text: "Level 2")
    label.name = "game.label.level"
    label.accessibilityValue = "locked"
    label.position = CGPoint(x: 100, y: 100)
    scene.addChild(label)

    let hidden = SKNode()
    hidden.isHidden = true
    let underHidden = SKSpriteNode(color: .red, size: CGSize(width: 10, height: 10))
    underHidden.name = "game.hidden"
    hidden.addChild(underHidden)
    scene.addChild(hidden)

    let other = SKSpriteNode(color: .red, size: CGSize(width: 10, height: 10))
    other.name = "other.sprite"
    scene.addChild(other)

    let elements = byName(bridge.elements)
    XCTAssertEqual(Set(elements.keys), ["game.label.level"])
    XCTAssertEqual(elements["game.label.level"]?.accessibilityLabel, "Level 2")
    XCTAssertEqual(elements["game.label.level"]?.accessibilityValue, "locked")
    XCTAssertEqual(elements["game.label.level"]?.accessibilityTraits, .staticText)
  }

  func testANodeKeepsItsElementFromOneListToTheNext() {
    view.presentScene(scene)
    let sprite = SKSpriteNode(color: .red, size: CGSize(width: 20, height: 10))
    sprite.name = "game.sprite"
    sprite.position = CGPoint(x: 50, y: 30)
    scene.addChild(sprite)
    let first = bridge.elements.first
    sprite.position = CGPoint(x: 60, y: 30)
    let second = bridge.elements.first
    XCTAssertTrue(first === second)
    XCTAssertEqual(second?.accessibilityFrameInContainerSpace.minX ?? 0, 50, accuracy: 0.01)
  }

  func testTheListFollowsTheScene() {
    view.presentScene(scene)
    XCTAssertTrue(bridge.elements.isEmpty)
    let sprite = SKSpriteNode(color: .red, size: CGSize(width: 20, height: 10))
    sprite.name = "game.sprite"
    sprite.position = CGPoint(x: 50, y: 30)
    scene.addChild(sprite)
    let height = TestScreen.iPhone.metrics.sceneSize.height
    assertEqual(
      bridge.elements.first?.accessibilityFrameInContainerSpace ?? .zero,
      CGRect(x: 40, y: height - 35, width: 20, height: 10))
    sprite.removeFromParent()
    XCTAssertTrue(bridge.elements.isEmpty)
  }

  // MARK: - Private

  private func startCard() -> PremiumCard {
    PremiumCard.make(
      .start,
      texts: PremiumTexts(provider: PremiumTextProviderStub()),
      prices: PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true),
      links: PremiumLinks(privacy: URL(string: "https://example.com/p"), terms: URL(string: "https://example.com/t")))
  }

  private func assertEqual(_ frame: CGRect, _ expected: CGRect, line: UInt = #line) {
    for (a, b) in [(frame.minX, expected.minX), (frame.minY, expected.minY), (frame.width, expected.width),
                   (frame.height, expected.height)] {
      XCTAssertEqual(a, b, accuracy: 0.01, "\(frame) is not \(expected)", line: line)
    }
  }

  private func byName(_ elements: [UIAccessibilityElement]) -> [String: UIAccessibilityElement] {
    Dictionary(elements.compactMap { element in element.accessibilityIdentifier.map { ($0, element) } }) { first, _ in first }
  }
}
