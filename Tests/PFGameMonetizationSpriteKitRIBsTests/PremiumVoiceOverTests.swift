// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitRIBs
import ModaalSpriteKitSupport
import ModaalSpriteKitUtils
@testable import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import XCTest

/// What VoiceOver and a UI test find on the cards, as the view lists it, and what VoiceOver is told.
@MainActor
final class PremiumVoiceOverTests: XCTestCase {

  private let metrics = TestScreen.iPhone.metrics
  private var view: AccessibleSKView!
  private var scene: SKScene!
  private var posts: [(notification: UIAccessibility.Notification, node: SKNode?)] = []
  private var systemPost: ((UIAccessibility.Notification, SKNode?) -> Void)!

  override func setUp() async throws {
    view = AccessibleSKView(frame: CGRect(origin: .zero, size: metrics.sceneSize))
    scene = SKScene(size: metrics.sceneSize)
    scene.anchorPoint = .zero
    scene.scaleMode = .resizeFill
    let play = Button(texture: nil, size: CGSize(width: 80, height: 80))
    play.accessibilityLabel = "Play"
    scene.addChild(play)
    systemPost = VoiceOver.post
    VoiceOver.post = { [weak self] in self?.posts.append(($0, $1)) }
  }

  override func tearDown() async throws {
    VoiceOver.post = systemPost
  }

  // MARK: - A card

  func testTheStartCardIsReadFromItsTitleToItsCloseIcon() {
    let card = up(.start)
    XCTAssertEqual(labels(), [
      card.content.title, card.content.text,
      card.content.buttons[0].title, card.content.buttons[1].title,
      "Privacy Policy", "Terms and Conditions", "Restore purchases", "Close",
    ])
    XCTAssertEqual(identifiers(), [
      "premium.card.start", "premium.text", "premium.button.monthly", "premium.button.lifetime",
      "premium.link.privacy", "premium.link.terms", "premium.link.restore", "premium.button.close",
    ])
  }

  func testEveryCardReadsItsTextsInEachLanguage() {
    for language in ["en", "de", "ar", "ja"] {
      for kind in PremiumCard.Kind.allCases {
        let card = up(kind, language: language)
        let content = card.content
        XCTAssertEqual(
          labels(),
          [content.title, content.text] + content.buttons.map(\.title) + content.links.map(\.title) + [content.closeLabel],
          "\(kind) in \(language)")
        XCTAssertEqual(identifiers().first, "premium.card.\(kind.rawValue)")
        card.removeFromParent()
      }
    }
  }

  func testTheTitleIsAHeadingTheTextIsTextAndTheRestAreButtons() {
    _ = up(.start)
    let traits = elements().map(\.accessibilityTraits)
    XCTAssertEqual(traits.first, [.header, .staticText])
    XCTAssertEqual(traits.dropFirst().first, .staticText)
    XCTAssertTrue(traits.dropFirst(2).allSatisfy { $0 == .button })
  }

  func testAPriceIsReadWithItsTerms() throws {
    let card = up(.start)
    let read = elements()
    for (index, button) in card.content.buttons.enumerated() {
      XCTAssertEqual(read[2 + index].accessibilityLabel, button.title)
      XCTAssertEqual(read[2 + index].accessibilityValue, try XCTUnwrap(button.terms))
    }
    XCTAssertTrue(read.dropFirst(4).allSatisfy { $0.accessibilityValue == nil })
  }

  func testAFingerOnTheTermsIsOnTheirButton() throws {
    for screen in TestScreen.allCases {
      let card = PremiumCardNode(card: content(.start), skin: PlainPremiumSkin(), isRightToLeft: false)
      card.layout(with: screen.metrics)
      for (action, terms) in card.termsLabels {
        let button = try XCTUnwrap(card.controls[action])
        let bounds = try XCTUnwrap(button.touchBounds)
        XCTAssertTrue(bounds.contains(CGRect(origin: CGPoint(x: -button.size.width / 2, y: -button.size.height / 2), size: button.size)))
        XCTAssertTrue(bounds.contains(terms.position), "\(action) on \(screen)")
        XCTAssertTrue(terms.parent === button)
      }
    }
  }

  func testABusyCardKeepsItsTextsAndTakesItsControlsAway() {
    let card = up(.start)
    card.setBusy(true)
    XCTAssertEqual(identifiers(), ["premium.card.start", "premium.text"])
    card.setBusy(false)
    XCTAssertEqual(identifiers().count, 8)
  }

  func testNewPricesAreReadInPlaceAndVoiceOverIsTold() {
    let card = up(.start)
    posts = []
    card.update(content(.start, prices: PremiumPrices(monthly: "$2.49", lifetime: "$14.99", monthlyOfferOpen: true)))
    XCTAssertTrue(labels()[2].contains("$2.49"), labels()[2])
    XCTAssertEqual(posts.map(\.notification), [.layoutChanged])
  }

  // MARK: - What is under a card

  func testOnlyTheCardIsFoundWhileItIsUp() {
    let flow = PremiumFlowNode(skin: PlainPremiumSkin(), isRightToLeft: false)
    scene.addChild(flow)
    flow.layout(with: metrics)
    present()
    XCTAssertEqual(labels(), ["Play"])
    flow.show(content(.offline))
    XCTAssertFalse(labels().contains("Play"))
    XCTAssertEqual(identifiers().first, "premium.card.offline")
  }

  func testOnlyTheGateIsFoundWhileItIsOverTheCard() {
    let flow = PremiumFlowNode(skin: PlainPremiumSkin(), isRightToLeft: false)
    scene.addChild(flow)
    flow.layout(with: metrics)
    flow.show(content(.start))
    let gate = GateDouble()
    flow.placeGate(gate)
    flow.gateParent.addChild(gate.skNode)
    present()
    XCTAssertEqual(labels(), ["7"])
    gate.skNode.removeFromParent()
    XCTAssertEqual(identifiers().first, "premium.card.start")
  }

  // MARK: - Where VoiceOver goes

  func testVoiceOverGoesToTheTitleOfACardThatIsUpAndBackOnceItHasGone() {
    let flow = PremiumFlowNode(skin: PlainPremiumSkin(), isRightToLeft: false)
    flow.layout(with: metrics)
    flow.show(content(.start))
    XCTAssertEqual(posts.map(\.notification), [.screenChanged])
    XCTAssertTrue(posts[0].node === flow.cardNode?.titleLabel)

    posts = []
    var removedFirst = false
    flow.hideCard { [unowned self] in removedFirst = posts.isEmpty }
    XCTAssertTrue(removedFirst)
    XCTAssertEqual(posts.map(\.notification), [.screenChanged])
    XCTAssertNil(posts[0].node)
  }

  func testVoiceOverGoesToTheCardThatFollowsAnother() {
    let flow = PremiumFlowNode(skin: PlainPremiumSkin(), isRightToLeft: false)
    flow.layout(with: metrics)
    flow.show(content(.ended))
    posts = []
    flow.show(content(.premium))
    XCTAssertEqual(posts.map(\.notification), [.screenChanged])
    XCTAssertTrue(posts[0].node === flow.cardNode?.titleLabel)
  }

  func testACardThatLeavesListsNothing() {
    let card = up(.start)
    card.slideOut()
    XCTAssertEqual(labels(), [])
    card.slideIn()
    XCTAssertEqual(identifiers().first, "premium.card.start")
  }

  // MARK: - The escape gesture

  func testTheEscapeGestureOnAnyElementClosesTheCard() throws {
    let card = up(.start)
    var sent: [PremiumCardAction] = []
    card.onAction = { sent.append($0) }
    XCTAssertTrue(try XCTUnwrap(elements().first).accessibilityPerformEscape())
    XCTAssertEqual(sent, [.close])

    card.setBusy(true)
    XCTAssertFalse(try XCTUnwrap(elements().first).accessibilityPerformEscape())
    XCTAssertEqual(sent, [.close])
  }

  // MARK: - An app's own popup

  func testAPopupWithoutAReadingOrderListsWhatIsOnIt() {
    let popup = PopupDouble(skin: PlainPremiumSkin(), isRightToLeft: false)
    scene.addChild(popup)
    popup.layout(with: metrics)
    popup.slideIn()
    present()
    XCTAssertEqual(Set(labels()), ["Sound", "Close"])
  }

  // MARK: - The wait

  func testTheWaitIsTheOnlyElementAndIsSpokenOfOnceItsIndicatorShows() {
    let clock = PremiumClockFake()
    let wait = PremiumWaitNode.show(on: scene, skin: PlainPremiumSkin(), clock: clock, zPosition: 50)
    wait.layout(with: metrics)
    present()
    XCTAssertEqual(identifiers(), ["premium.wait"])
    XCTAssertTrue(posts.isEmpty)
    clock.advance(by: PremiumWaitNode.indicatorDelay)
    XCTAssertEqual(posts.map(\.notification), [.screenChanged])
    XCTAssertTrue(posts[0].node === wait)

    PremiumWaitNode.hide(from: scene)
    XCTAssertEqual(posts.count, 2)
    XCTAssertNil(posts[1].node)
    XCTAssertEqual(labels(), ["Play"])
  }

  func testAWaitThatEndsAtOnceIsNeverSpokenOf() {
    PremiumWaitNode.show(on: scene, skin: PlainPremiumSkin(), clock: PremiumClockFake(), zPosition: 50)
    PremiumWaitNode.hide(from: scene)
    XCTAssertTrue(posts.isEmpty)
  }

  func testAnAppMayWordTheWaitItself() {
    let wait = PremiumWaitNode(skin: PlainPremiumSkin(), clock: PremiumClockFake())
    wait.accessibilityLabel = "One moment"
    XCTAssertEqual(wait.accessibilityLabel, "One moment")
  }

  // MARK: - Private

  private func content(
    _ kind: PremiumCard.Kind, language: String = "en",
    prices: PremiumPrices = PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true)
  ) -> PremiumCard {
    PremiumCard.make(
      kind,
      texts: PremiumTexts(provider: PremiumTextProviderStub(language: language)),
      prices: prices,
      links: PremiumLinks(privacy: URL(string: "https://example.com/p"), terms: URL(string: "https://example.com/t")))
  }

  /// A card on the scene, up. Out of a view its slide ends at once; the scene goes on the view after.
  private func up(_ kind: PremiumCard.Kind, language: String = "en") -> PremiumCardNode {
    view.presentScene(nil)
    let card = PremiumCardNode(
      card: content(kind, language: language), skin: PlainPremiumSkin(),
      isRightToLeft: PremiumTexts.isRightToLeft(language))
    card.zPosition = 10
    scene.addChild(card)
    card.layout(with: metrics)
    card.slideIn()
    present()
    return card
  }

  private func present() {
    view.presentScene(scene)
  }

  private func elements() -> [UIAccessibilityElement] {
    (view.accessibilityElements ?? []).compactMap { $0 as? UIAccessibilityElement }
  }

  private func labels() -> [String] {
    elements().map { $0.accessibilityLabel ?? "no label" }
  }

  private func identifiers() -> [String?] {
    elements().map(\.accessibilityIdentifier)
  }
}

/// An app's gate on a plain node, with one key.
private final class GateDouble: SKNode {
  override init() {
    super.init()
    let key = Button(texture: nil, size: CGSize(width: 60, height: 60))
    key.accessibilityLabel = "7"
    addChild(key)
  }

  @available(*, unavailable)
  required init?(coder aDecoder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }
}

/// An app's popup that gives no reading order.
private final class PopupDouble: PremiumPopoverHost {
  override func layoutCard(_ layout: PremiumCardLayout) -> CGSize {
    let button = Button(texture: nil, size: CGSize(width: 200, height: 50))
    button.accessibilityLabel = "Sound"
    card.addChild(button)
    return CGSize(width: 400, height: 200)
  }
}
