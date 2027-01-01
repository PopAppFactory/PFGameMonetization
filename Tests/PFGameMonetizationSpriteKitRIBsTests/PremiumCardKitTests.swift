// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import XCTest

@MainActor
final class PremiumCardKitTests: XCTestCase {

  private let prices = PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true)
  private let links = PremiumLinks(privacy: URL(string: "https://example.com/p"), terms: URL(string: "https://example.com/t"))

  // MARK: - Layout

  func testTheShorterSidePicksTheSizes() {
    let cases: [(CGFloat, PremiumCardLayout.SizeClass, CGFloat)] = [
      (1032, .large, 954), (1024, .large, 954), (834, .medium, 826), (820, .medium, 826),
      (744, .mini, 794), (700.5, .mini, 794), (700, .short, 760), (600, .short, 760),
      (520, .compact, 620), (402, .compact, 620),
    ]
    for (side, sizeClass, width) in cases {
      let layout = PremiumCardLayout.standard(shorterSide: side, safeArea: CGSize(width: 2000, height: 2000))
      XCTAssertEqual(layout.sizeClass, sizeClass, "\(side)")
      XCTAssertEqual(layout.cardWidth, width, "\(side)")
      XCTAssertEqual(layout.columnStandsInARow, side <= 700, "\(side)")
    }
  }

  /// A scene counts as upright by the width of its safe area, which the landscape phones exceed.
  func testAPhoneHeldUprightGetsANarrowCard() {
    for (size, isNarrow) in [
      (CGSize(width: 320, height: 568), true), (CGSize(width: 375, height: 667), true), (CGSize(width: 440, height: 956), true),
      (CGSize(width: 520, height: 900), true), (CGSize(width: 521, height: 900), false),
      (CGSize(width: 568, height: 320), false), (CGSize(width: 750, height: 402), false),
    ] {
      let layout = PremiumCardLayout.standard(shorterSide: min(size.width, size.height), safeArea: size)
      XCTAssertEqual(layout.isNarrow, isNarrow, "\(size)")
      XCTAssertEqual(layout.scaled(by: 0.5).isNarrow, isNarrow, "\(size)")
    }
    // An iPad's card never is, also where a skin leaves it little room.
    XCTAssertFalse(PremiumCardLayout.standard(shorterSide: 744, safeArea: CGSize(width: 500, height: 1100)).isNarrow)
  }

  func testNoCardIsWiderThanTheSafeAreaLessItsMargins() {
    let layout = PremiumCardLayout.standard(shorterSide: 375, safeArea: CGSize(width: 360, height: 600))
    XCTAssertEqual(layout.cardWidth, 360 - 34)
    XCTAssertLessThanOrEqual(layout.buttonsWidth, layout.cardWidth - layout.padding * 2)
  }

  func testShrinkingKeepsEveryControlAtLeast44PointsTall() {
    let layout = PremiumCardLayout.standard(shorterSide: 375, safeArea: CGSize(width: 667, height: 375))
      .scaled(by: 0.5)
    XCTAssertGreaterThanOrEqual(layout.buttonHeight, 44)
    XCTAssertGreaterThanOrEqual(layout.closeSide, 44)
    XCTAssertGreaterThanOrEqual(layout.linkLineHeight, 44)
  }

  func testEveryCardFitsTheSafeAreaWithItsControlsOnItOnEveryScreen() {
    for language in ["en", "de", "ar"] {
      for screen in TestScreen.allCases {
        for kind in PremiumCard.Kind.allCases {
          let (card, scene) = laidOut(kind, on: screen, language: language)
          let tag = "\(kind) on \(screen) in \(language)"
          let frame = cardFrame(card)
          let safe = screen.metrics.safeArea
          XCTAssertTrue(safe.insetBy(dx: -0.5, dy: -0.5).contains(frame), "\(tag): \(frame) outside \(safe)")
          let layout = try! XCTUnwrap(card.layout)
          for (action, button) in card.controls {
            let rect = button.rect(size: button.size, in: scene)
            XCTAssertTrue(frame.insetBy(dx: -0.5, dy: -0.5).contains(rect), "\(tag): \(action) off the card")
            XCTAssertGreaterThanOrEqual(button.size.height, 44, "\(tag): \(action)")
          }
          if let close = card.closeButton {
            XCTAssertTrue(frame.contains(close.rect(size: close.size, in: scene)), "\(tag): close off the card")
            XCTAssertGreaterThanOrEqual(close.size.width, 44, "\(tag)")
          }
          for label in [card.titleLabel, card.textLabel].compactMap({ $0 }) {
            let rect = label.calculateAccumulatedFrame()
            XCTAssertLessThanOrEqual(rect.width, layout.cardWidth, "\(tag): \(label.name ?? "")")
          }
        }
      }
    }
  }

  func testTheTermsStandUnderTheirButtons() {
    for screen in TestScreen.allCases {
      let (card, scene) = laidOut(.start, on: screen)
      for action in [PremiumCardAction.choose(.monthly), .choose(.lifetime)] {
        let button = try! XCTUnwrap(card.controls[action])
        let terms = try! XCTUnwrap(card.termsLabels[action])
        let buttonCentre = button.convert(CGPoint.zero, to: scene)
        let termsCentre = terms.convert(CGPoint.zero, to: scene)
        XCTAssertEqual(termsCentre.x, buttonCentre.x, accuracy: 0.5, "\(screen)")
        XCTAssertLessThan(termsCentre.y, buttonCentre.y - button.size.height / 2, "\(screen)")
      }
    }
  }

  func testTheStartCardsButtonsStandInARowUnlessTheCardIsNarrow() {
    for screen in TestScreen.allCases {
      let (card, scene) = laidOut(.start, on: screen)
      let monthly = card.controls[.choose(.monthly)]!.convert(CGPoint.zero, to: scene)
      let lifetime = card.controls[.choose(.lifetime)]!.convert(CGPoint.zero, to: scene)
      if screen.isUpright {
        XCTAssertEqual(monthly.x, lifetime.x, accuracy: 0.5, "\(screen)")
        XCTAssertGreaterThan(monthly.y, lifetime.y, "\(screen)")
      } else {
        XCTAssertEqual(monthly.y, lifetime.y, accuracy: 0.5, "\(screen)")
        XCTAssertLessThan(monthly.x, lifetime.x, "\(screen)")
      }
    }
  }

  func testThePremiumCardsColumnStandsInARowOnShortScreens() {
    for screen in TestScreen.allCases {
      let (card, scene) = laidOut(.premium, on: screen)
      let monthly = card.controls[.buy(.monthly)]!.convert(CGPoint.zero, to: scene)
      let lifetime = card.controls[.buy(.lifetime)]!.convert(CGPoint.zero, to: scene)
      if screen.metrics.shorterSide <= 700, !screen.isUpright {
        XCTAssertEqual(monthly.y, lifetime.y, accuracy: 0.5, "\(screen)")
      } else {
        XCTAssertEqual(monthly.x, lifetime.x, accuracy: 0.5, "\(screen)")
        XCTAssertGreaterThan(monthly.y, lifetime.y, "\(screen)")
      }
    }
  }

  func testACardMovesOffACoveredRegion() {
    var metrics = TestScreen.iPad13.metrics
    let banner = CGRect(x: 0, y: metrics.safeArea.midY + 120, width: metrics.sceneSize.width, height: 400)
    metrics.coveredRegions = [banner]
    let card = PremiumCardNode(card: card(.ended), skin: PlainPremiumSkin(), isRightToLeft: false)
    card.layout(with: metrics)
    XCTAssertFalse(cardFrame(card).intersects(banner))
    XCTAssertTrue(metrics.safeArea.contains(cardFrame(card)))
  }

  func testWhereNothingClearsTheRegionsTheCardStaysCentred() {
    let safe = CGRect(x: 0, y: 0, width: 800, height: 400)
    let centre = PremiumPopoverHost.cardCentre(
      size: CGSize(width: 700, height: 300), safeArea: safe, coveredRegions: [safe.insetBy(dx: 100, dy: 100)])
    XCTAssertEqual(centre, CGPoint(x: 400, y: 200))
  }

  func testTheCardAndTheWaitStandInTheSkinsCardArea() {
    let skin = FramedSkin()
    for screen in TestScreen.allCases {
      let metrics = screen.metrics
      let area = skin.cardArea(on: metrics)
      XCTAssertNotEqual(area.midX, metrics.safeArea.midX, "\(screen)")

      let card = PremiumCardNode(card: card(.ended), skin: skin, isRightToLeft: false)
      card.layout(with: metrics)
      XCTAssertEqual(card.cardCentre, CGPoint(x: area.midX, y: area.midY), "\(screen)")
      XCTAssertEqual(card.metrics, metrics, "\(screen)")

      let wait = PremiumWaitNode(skin: skin, clock: PremiumClockFake())
      wait.layout(with: metrics)
      XCTAssertEqual(wait.indicator.position, card.cardCentre, "\(screen)")
      XCTAssertTrue(wait.takesTouch(at: CGPoint(x: 1, y: 1)), "\(screen): the wait covers the whole scene")
    }
  }

  func testLayingTheCardOutAgainTakesTheCardAreaOnce() {
    let card = PremiumCardNode(card: card(.ended), skin: FramedSkin(), isRightToLeft: false)
    card.layout(with: TestScreen.iPhone.metrics)
    let centre = card.cardCentre
    let size = card.cardSize
    card.relayout()
    card.update(self.card(.ended))
    XCTAssertEqual(card.cardCentre, centre)
    XCTAssertEqual(card.cardSize, size)
  }

  func testTheWaitsIndicatorKeepsOffACoveredRegion() {
    var metrics = TestScreen.iPhone.metrics
    let block = CGRect(x: metrics.safeArea.midX - 40, y: metrics.safeArea.midY - 10, width: 80, height: 80)
    metrics.coveredRegions = [block]
    let wait = PremiumWaitNode(skin: PlainPremiumSkin(), clock: PremiumClockFake())
    wait.layout(with: metrics)
    let side = PremiumWaitNode.indicatorSide
    XCTAssertFalse(wait.indicator.rect(size: CGSize(width: side, height: side), in: wait).intersects(block))
  }

  func testACardsButtonsSetTheirTitlesInOneSize() throws {
    let long = PremiumPrices(monthly: "$1.99", lifetime: "HUF 12,990.00", monthlyOfferOpen: true)
    for language in ["en", "de", "hu", "ru", "ar"] {
      let texts = PremiumTexts(provider: PremiumTextProviderStub(language: language))
      for screen in TestScreen.allCases {
        for kind in [PremiumCard.Kind.start, .premium] {
          let node = PremiumCardNode(
            card: PremiumCard.make(kind, texts: texts, prices: long, links: links), skin: PlainPremiumSkin(),
            isRightToLeft: PremiumTexts.isRightToLeft(language))
          node.layout(with: screen.metrics)
          let tag = "\(kind) on \(screen) in \(language)"
          XCTAssertEqual(node.buttonTitleLabels.count, 2, tag)
          let sizes = try node.buttonTitleLabels.values.map { label in
            try XCTUnwrap(label.attributedText?.attribute(.font, at: 0, effectiveRange: nil) as? UIFont).pointSize
          }
          XCTAssertEqual(Set(sizes).count, 1, "\(tag): \(sizes)")
          for (action, label) in node.buttonTitleLabels {
            let button = try XCTUnwrap(node.controls[action])
            XCTAssertLessThanOrEqual(label.frame.width, button.size.width, tag)
          }
        }
      }
    }
  }

  // MARK: - Right to left

  func testARightToLeftCardMirrors() {
    let (card, scene) = laidOut(.start, on: .iPhone, language: "ar")
    let monthly = card.controls[.choose(.monthly)]!.convert(CGPoint.zero, to: scene)
    let lifetime = card.controls[.choose(.lifetime)]!.convert(CGPoint.zero, to: scene)
    XCTAssertGreaterThan(monthly.x, lifetime.x, "the first plan stands on the right")
    XCTAssertLessThan(card.closeButton!.position.x, 0, "the close icon sits top left")
    let ltr = laidOut(.start, on: .iPhone).card
    XCTAssertGreaterThan(ltr.closeButton!.position.x, 0)
  }

  // MARK: - Actions and busy

  func testEachControlSendsItsAction() {
    let card = PremiumCardNode(card: card(.start), skin: PlainPremiumSkin(), isRightToLeft: false)
    card.layout(with: TestScreen.iPhone.metrics)
    var sent: [PremiumCardAction] = []
    card.onAction = { sent.append($0) }
    for action in [PremiumCardAction.choose(.monthly), .choose(.lifetime), .privacy, .terms, .restore] {
      card.controls[action]?.action?()
    }
    card.closeButton?.action?()
    XCTAssertEqual(sent, [.choose(.monthly), .choose(.lifetime), .privacy, .terms, .restore, .close])
  }

  func testATouchOutsideTheCardClosesItAndOneOnItDoesNot() {
    let card = PremiumCardNode(card: card(.start), skin: PlainPremiumSkin(), isRightToLeft: false)
    card.layout(with: TestScreen.iPhone.metrics)
    card.slideIn()
    var sent: [PremiumCardAction] = []
    card.onAction = { sent.append($0) }
    card.touchEnded(at: card.cardCentre)
    XCTAssertEqual(sent, [])
    card.touchEnded(at: CGPoint(x: 1, y: 1))
    XCTAssertEqual(sent, [.close])
  }

  func testABusyCardDimsAndTakesNoTouch() {
    let card = PremiumCardNode(card: card(.premium), skin: PlainPremiumSkin(), isRightToLeft: false)
    card.layout(with: TestScreen.iPhone.metrics)
    card.slideIn()
    var sent: [PremiumCardAction] = []
    card.onAction = { sent.append($0) }
    card.setBusy(true)
    for button in card.controls.values {
      XCTAssertEqual(button.alpha, PremiumCardNode.busyAlpha, accuracy: 0.001)
      XCTAssertFalse(button.isEnabled)
    }
    XCTAssertEqual(card.closeButton?.isEnabled, false)
    card.controls[.buy(.monthly)]?.action?()
    card.touchEnded(at: CGPoint(x: 1, y: 1))
    XCTAssertEqual(sent, [])

    card.setBusy(false)
    XCTAssertTrue(card.controls.values.allSatisfy { $0.isEnabled && $0.alpha == 1 })
    card.update(self.card(.premium))
    XCTAssertTrue(card.controls.values.allSatisfy(\.isEnabled))
  }

  func testAnUpdateKeepsTheBusyState() {
    let card = PremiumCardNode(card: card(.premium), skin: PlainPremiumSkin(), isRightToLeft: false)
    card.layout(with: TestScreen.iPhone.metrics)
    card.setBusy(true)
    card.update(self.card(.premium))
    XCTAssertTrue(card.controls.values.allSatisfy { !$0.isEnabled })
  }

  func testASkinWithItsOwnSizesLaysTheCardOutOnThem() {
    let skin = SizedSkin()
    for screen in TestScreen.allCases {
      let scene = SKScene(size: screen.metrics.sceneSize)
      let node = PremiumCardNode(card: card(.premium), skin: skin, isRightToLeft: false)
      scene.addChild(node)
      node.layout(with: screen.metrics)
      let layout = try! XCTUnwrap(node.layout)
      XCTAssertEqual(layout.cardWidth, skin.layout(for: screen.metrics).cardWidth, "\(screen)")
      XCTAssertTrue(
        screen.metrics.safeArea.insetBy(dx: -0.5, dy: -0.5).contains(cardFrame(node)),
        "\(screen): \(cardFrame(node))")
      for button in node.controls.values where button.name?.hasPrefix("premium.button") == true {
        XCTAssertEqual(button.size.height, layout.buttonHeight, "\(screen)")
        XCTAssertGreaterThanOrEqual(button.size.height, 44, "\(screen)")
      }
    }
  }

  /// Art stands beside the close icon, so a title under it can have the card's width.
  func testASkinCanGiveATitleUnderArtTheCardsWidth() throws {
    for screen in TestScreen.allCases where !screen.isUpright {
      for (isWide, lines) in [(false, CGFloat(2)), (true, 1)] {
        let card = card(.offline)
        let node = PremiumCardNode(
          card: card, skin: WideTitleSkin(isWide: isWide, title: card.title), isRightToLeft: false)
        node.layout(with: screen.metrics)
        let layout = try XCTUnwrap(node.layout)
        let title = try XCTUnwrap(node.titleLabel)
        XCTAssertEqual((title.frame.height / layout.titleLineHeight).rounded(), lines, "\(screen)")
        let icon = try XCTUnwrap(node.closeButton)
        // SpriteKit pads a label's frame by a point or so on each side.
        XCTAssertLessThan(title.frame.maxY - 2, icon.position.y - icon.size.height / 2, "\(screen)")
      }
    }
  }

  func testASkinCanGiveEachCardArtOfItsOwn() {
    let skin = OfflineArtSkin()
    for (kind, name) in [(PremiumCard.Kind.start, "animals"), (.premium, "animals"), (.ended, "animals"),
                         (.offline, "no connection"), (.pending, nil)] {
      let node = PremiumCardNode(card: card(kind), skin: skin, isRightToLeft: false)
      node.layout(with: TestScreen.iPhone.metrics)
      XCTAssertEqual(node.artNode?.name, name, "\(kind)")
    }
  }

  func testFollowingTheSceneWatchesItsSizeAndSafeArea() {
    let node = PremiumCardNode(card: card(.start), skin: PlainPremiumSkin(), isRightToLeft: false)
    XCTAssertNil(node.action(forKey: "premium.watchScene"))
    node.followScene()
    XCTAssertNotNil(node.action(forKey: "premium.watchScene"))
  }

  // MARK: - Names

  func testTheNodesCarryTheirNames() {
    let expected: [PremiumCard.Kind: [String]] = [
      .start: ["premium.button.monthly", "premium.button.lifetime", "premium.link.privacy", "premium.link.terms", "premium.link.restore"],
      .ended: ["premium.button.getPremium"],
      .premium: ["premium.button.buyMonthly", "premium.button.buyLifetime", "premium.link.privacy", "premium.link.terms", "premium.link.restore"],
      .pending: ["premium.button.ok"],
      .offline: ["premium.button.ok"],
    ]
    for (kind, names) in expected {
      let (card, _) = laidOut(kind, on: .iPhone)
      XCTAssertEqual(card.name, "premium.card.\(kind.rawValue)")
      XCTAssertEqual(Set(card.controls.values.compactMap(\.name)), Set(names), "\(kind)")
      XCTAssertTrue(card.controls.values.allSatisfy { $0.accessibilityIdentifier == $0.name })
      XCTAssertEqual(card.closeButton?.name, "premium.button.close")
    }
  }

  func testTheCloseIconSpeaksTheAppsLanguage() {
    let texts = PremiumTexts(provider: PremiumTextProviderStub(language: "de"))
    for kind in PremiumCard.Kind.allCases {
      let content = PremiumCard.make(kind, texts: texts, prices: nil, links: PremiumLinks(privacy: nil, terms: nil))
      let node = PremiumCardNode(card: content, skin: PlainPremiumSkin(), isRightToLeft: false)
      node.layout(with: TestScreen.iPhone.metrics)
      XCTAssertEqual(node.closeButton?.accessibilityLabel, "Schließen", "\(kind)")
    }
  }

  // MARK: - The wait

  func testTheWaitTakesEveryTouchAndShowsItsIndicatorAfterAThirdOfASecond() {
    let clock = PremiumClockFake()
    let wait = PremiumWaitNode(skin: PlainPremiumSkin(), clock: clock)
    let metrics = TestScreen.iPhone.metrics
    wait.layout(with: metrics)
    XCTAssertEqual(wait.name, "premium.wait")
    XCTAssertEqual(wait.indicator.name, "premium.wait.indicator")
    XCTAssertTrue(wait.takesTouch(at: CGPoint(x: 1, y: 1)))
    XCTAssertTrue(wait.takesTouch(at: CGPoint(x: metrics.frame.maxX - 1, y: metrics.frame.maxY - 1)))
    XCTAssertFalse(wait.isIndicatorShown)
    clock.advance(by: 0.299)
    XCTAssertFalse(wait.isIndicatorShown)
    clock.advance(by: 0.002)
    XCTAssertTrue(wait.isIndicatorShown)
    XCTAssertEqual(wait.indicator.position, CGPoint(x: metrics.safeArea.midX, y: metrics.safeArea.midY))
  }

  func testTheIndicatorShowsAtAThirdOfASecond() {
    let clock = PremiumClockFake()
    let wait = PremiumWaitNode(skin: PlainPremiumSkin(), clock: clock)
    clock.advance(by: PremiumWaitNode.indicatorDelay)
    XCTAssertTrue(wait.isIndicatorShown)
  }

  func testTheWaitCoversItsParentOnceAndGoes() {
    let scene = SKScene(size: TestScreen.iPhone.metrics.sceneSize)
    let clock = PremiumClockFake()
    let first = PremiumWaitNode.show(on: scene, skin: PlainPremiumSkin(), clock: clock, zPosition: 50)
    let second = PremiumWaitNode.show(on: scene, skin: PlainPremiumSkin(), clock: clock, zPosition: 50)
    XCTAssertTrue(first === second)
    XCTAssertEqual(scene.children.count, 1)
    XCTAssertEqual(first.zPosition, 50)

    PremiumWaitNode.hide(from: scene)
    XCTAssertTrue(scene.children.isEmpty)
    PremiumWaitNode.hide(from: scene)
  }

  func testLayingTheWaitOutAgainReplacesItsWash() {
    let wait = PremiumWaitNode(skin: PlainPremiumSkin(), clock: PremiumClockFake())
    wait.layout(with: TestScreen.iPhone.metrics)
    let count = wait.children.count
    wait.layout(with: TestScreen.iPhone.metrics)
    wait.layout(with: TestScreen.iPhone.metrics)
    XCTAssertEqual(wait.children.count, count)
  }

  // MARK: - Private

  private func card(_ kind: PremiumCard.Kind, language: String = "en") -> PremiumCard {
    PremiumCard.make(kind, texts: PremiumTexts(provider: PremiumTextProviderStub(language: language)), prices: prices, links: links)
  }

  private func laidOut(
    _ kind: PremiumCard.Kind, on screen: TestScreen, language: String = "en"
  ) -> (card: PremiumCardNode, scene: SKScene) {
    let metrics = screen.metrics
    let scene = SKScene(size: metrics.sceneSize)
    let node = PremiumCardNode(
      card: card(kind, language: language), skin: SkinSpy(), isRightToLeft: PremiumTexts.isRightToLeft(language))
    scene.addChild(node)
    node.layout(with: metrics)
    node.slideIn()
    return (node, scene)
  }

  private func cardFrame(_ card: PremiumCardNode) -> CGRect {
    CGRect(
      x: card.cardCentre.x - card.cardSize.width / 2, y: card.cardCentre.y - card.cardSize.height / 2,
      width: card.cardSize.width, height: card.cardSize.height)
  }
}

/// A skin whose app draws a frame at the left and the top of its scene.
private final class FramedSkin: PlainPremiumSkin {
  override func cardArea(on metrics: PremiumSceneMetrics) -> CGRect {
    CGRect(
      x: metrics.safeArea.minX + 24, y: metrics.safeArea.minY,
      width: metrics.safeArea.width - 24, height: metrics.safeArea.height - 12)
  }
}

/// A skin with narrower cards and taller buttons than the standard ones.
private final class SizedSkin: PlainPremiumSkin {
  override func layout(for metrics: PremiumSceneMetrics) -> PremiumCardLayout {
    var layout = PremiumCardLayout.standard(for: metrics)
    layout.cardWidth = min(560, layout.cardWidth)
    layout.buttonsWidth = min(layout.buttonsWidth, layout.cardWidth - layout.padding * 2)
    layout.buttonHeight = layout.buttonHeight + 10
    layout.titleSize *= 0.8
    layout.titleLineHeight *= 0.8
    return layout
  }
}

/// A skin with art on every card, in whose type `title` is nearly as long as the card is wide. The title
/// gets that width or not.
private final class WideTitleSkin: PlainPremiumSkin {
  init(isWide: Bool, title: String) {
    self.isWide = isWide
    self.title = title
    super.init()
  }

  override func layout(for metrics: PremiumSceneMetrics) -> PremiumCardLayout {
    var layout = super.layout(for: metrics)
    layout.isTitleUnderArtWide = isWide
    let length = (title as NSString).size(withAttributes: [.font: font(for: .title, size: layout.titleSize)]).width
    layout.titleSize *= layout.textWidth * 0.97 / length
    return layout
  }

  override func art(for card: PremiumCard, height: CGFloat) -> SKNode? {
    SKSpriteNode(color: .orange, size: CGSize(width: height, height: height))
  }

  private let isWide: Bool
  private let title: String
}

/// A skin with one picture for the cards that show art, and another for the offline card.
private final class OfflineArtSkin: PlainPremiumSkin {
  override func art(height: CGFloat) -> SKNode? { picture("animals", height) }

  override func art(for card: PremiumCard, height: CGFloat) -> SKNode? {
    card.kind == .offline ? picture("no connection", height) : super.art(for: card, height: height)
  }

  private func picture(_ name: String, _ height: CGFloat) -> SKNode {
    let node = SKSpriteNode(color: .orange, size: CGSize(width: height, height: height))
    node.name = name
    return node
  }
}
