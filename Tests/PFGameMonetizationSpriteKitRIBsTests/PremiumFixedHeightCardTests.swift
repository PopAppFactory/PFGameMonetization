// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import XCTest

/// Cards of one height, whatever is on them, and titles in lines the skin letters.
@MainActor
final class PremiumFixedHeightCardTests: XCTestCase {

  private let withLinks: [PremiumCard.Kind] = [.start, .premium]
  private let withoutLinks: [PremiumCard.Kind] = [.ended, .pending, .offline]

  // MARK: - The height

  /// Nothing leaves a card, and no piece runs into the one under it, in any of the package's languages.
  func testEveryCardHasTheLayoutsHeightInEveryLanguage() throws {
    for language in PremiumTexts.catalogueLanguages {
      for screen in TestScreen.allCases {
        let skin = OneSizeSkin()
        let size = skin.layout(for: screen.metrics)
        for kind in PremiumCard.Kind.allCases {
          let (card, _) = laidOut(kind, on: screen, language: language, skin: skin)
          let tag = "\(kind) on \(screen) in \(language)"
          XCTAssertEqual(card.cardSize, CGSize(width: size.cardWidth, height: try XCTUnwrap(size.height)), tag)
          XCTAssertTrue(screen.metrics.safeArea.contains(cardFrame(card)), tag)
          let pieces = try pieces(of: card)
          XCTAssertEqual(pieces.count, kind.hasLinks ? 5 : 4, tag)
          XCTAssertLessThanOrEqual(pieces[0].maxY, card.cardSize.height / 2, tag)
          XCTAssertGreaterThanOrEqual(try XCTUnwrap(pieces.last).minY, -card.cardSize.height / 2, tag)
          for (upper, lower) in zip(pieces, pieces.dropFirst()) {
            // SpriteKit pads a label's frame by a point or so on each side.
            XCTAssertGreaterThan(upper.minY + 2, lower.maxY, tag)
          }
          for button in card.controls.values {
            XCTAssertGreaterThanOrEqual(button.size.height, 44, tag)
          }
        }
      }
    }
  }

  func testWithLinksTheFreeRoomIsAboveAndBelowTheButtons() throws {
    for screen in TestScreen.allCases {
      for kind in withLinks {
        let (card, _) = laidOut(kind, on: screen)
        let layout = try XCTUnwrap(card.layout)
        let pieces = try pieces(of: card)
        let tag = "\(kind) on \(screen)"
        XCTAssertEqual(pieces[0].maxY, card.cardSize.height / 2 - layout.padding, accuracy: 1, tag)
        XCTAssertEqual(
          pieces[4].minY, -card.cardSize.height / 2 + (try XCTUnwrap(layout.paddingUnderLinks)), accuracy: 1, tag)
        let above = pieces[2].minY - pieces[3].maxY - layout.textToButtons
        let below = pieces[3].minY - pieces[4].maxY - layout.buttonsToLinks
        XCTAssertEqual(above, below, accuracy: 3, tag)
        XCTAssertGreaterThan(above, 3, tag)
      }
    }
  }

  func testWithoutLinksEverythingStandsInTheMiddle() throws {
    for screen in TestScreen.allCases {
      for kind in withoutLinks {
        let (card, _) = laidOut(kind, on: screen)
        let layout = try XCTUnwrap(card.layout)
        let pieces = try pieces(of: card)
        let tag = "\(kind) on \(screen)"
        XCTAssertEqual(pieces[0].maxY, -pieces[3].minY, accuracy: 1, tag)
        XCTAssertGreaterThan(card.cardSize.height / 2 - pieces[0].maxY, layout.padding + 3, tag)
        XCTAssertEqual(
          pieces[2].minY - pieces[3].maxY, try XCTUnwrap(layout.textToButtonWithoutLinks), accuracy: 3, tag)
      }
    }
  }

  func testTheTypeShrinksUntilTheCardHasRoom() throws {
    for screen in TestScreen.allCases {
      // A phone's card is full sooner: its buttons cannot get lower.
      let isPhone = screen.metrics.shorterSide <= 520
      let skin = OneSizeSkin(height: isPhone ? 0.8 : 0.7)
      let (card, _) = laidOut(.start, on: screen, skin: skin)
      let given = skin.layout(for: screen.metrics)
      let used = try XCTUnwrap(card.layout)
      XCTAssertEqual(card.cardSize.height, try XCTUnwrap(given.height), "\(screen)")
      XCTAssertLessThan(used.textSize, given.textSize, "\(screen)")
      XCTAssertEqual(used.textSize / given.textSize, used.titleSize / given.titleSize, accuracy: 0.001, "\(screen)")
    }
  }

  /// A phone held upright has room under the card, and the type stays as large as it is given.
  func testAHeightOverTheSafeAreasIsCutToIt() throws {
    let skin = OneSizeSkin(height: 10)
    for screen in [TestScreen.iPhonePortrait, .iPad11] {
      let (card, _) = laidOut(.start, on: screen, skin: skin)
      let layout = try XCTUnwrap(card.layout)
      XCTAssertEqual(card.cardSize.height, layout.maximumHeight, "\(screen)")
      XCTAssertEqual(layout.textSize, skin.layout(for: screen.metrics).textSize, "\(screen)")
    }
  }

  // MARK: - The buttons

  func testTheOnlyButtonCanBeAsWideAsTwo() throws {
    for (skin, isWide) in [(OneSizeSkin(), true), (PlainPremiumSkin(), false)] {
      for screen in [TestScreen.iPhone, .iPad11] {
        let (card, _) = laidOut(.ended, on: screen, skin: skin)
        let width = try XCTUnwrap(card.controls[.getPremium]).size.width
        let layout = try XCTUnwrap(card.layout)
        if isWide {
          XCTAssertEqual(width, layout.buttonsWidth, accuracy: 0.01, "\(screen)")
        } else {
          XCTAssertLessThan(width, layout.buttonsWidth, "\(screen)")
        }
      }
    }
  }

  // MARK: - The title

  func testASkinLettersATitleLineByLine() throws {
    let card = PremiumCard(
      kind: .pending, showsArt: true, title: "Subscription\nis pending user action", text: "Wait.",
      buttons: [PremiumCard.Button(action: .ok, title: "OK")], arrangement: .single)
    for screen in TestScreen.allCases {
      let node = PremiumCardNode(card: card, skin: TwoSizesSkin(), isRightToLeft: false)
      node.layout(with: screen.metrics)
      let layout = try XCTUnwrap(node.layout)
      let title = try XCTUnwrap(node.titleLabel)
      let drawn = try XCTUnwrap(title.attributedText)
      XCTAssertEqual(drawn.string, "SUBSCRIPTION\nis pending user action", "\(screen)")
      XCTAssertEqual(title.accessibilityLabel, "Subscription is pending user action", "\(screen)")
      XCTAssertEqual(title.name, "premium.title", "\(screen)")
      XCTAssertEqual((title as? UIAccessibilityIdentification)?.accessibilityIdentifier, "premium.card.pending", "\(screen)")
      XCTAssertEqual(fontSizes(of: drawn), [layout.titleSize, layout.titleSize * 0.7], "\(screen)")
      // Two lines, and none of them wraps.
      let height = layout.titleLineHeight * 1.7
      XCTAssertEqual(title.frame.height, height, accuracy: height * 0.12, "\(screen)")
    }
  }

  func testALineOfATitleThatIsTooLongGetsSmallerAndStaysWhole() throws {
    let long = "Subscription\n" + Array(repeating: "is pending user action", count: 3).joined(separator: " ")
    let card = PremiumCard(
      kind: .pending, showsArt: true, title: long, text: "Wait.",
      buttons: [PremiumCard.Button(action: .ok, title: "OK")], arrangement: .single)
    let node = PremiumCardNode(card: card, skin: TwoSizesSkin(), isRightToLeft: false)
    node.layout(with: TestScreen.iPhonePortrait.metrics)
    let layout = try XCTUnwrap(node.layout)
    let title = try XCTUnwrap(node.titleLabel)
    let sizes = fontSizes(of: try XCTUnwrap(title.attributedText))
    XCTAssertEqual(sizes[0], layout.titleSize, "the first line has room")
    XCTAssertLessThan(sizes[1], layout.titleSize * 0.5)
    // Beside the close icon, as there is no art over it.
    XCTAssertEqual(title.frame.width, layout.titleWidth, accuracy: 6)
    let height = layout.titleLineHeight * (1 + sizes[1] / layout.titleSize)
    XCTAssertEqual(title.frame.height, height, accuracy: height * 0.12)
  }

  func testATitleWithoutTheSkinsLinesIsTheKits() throws {
    let (card, _) = laidOut(.start, on: .iPhone, skin: PlainPremiumSkin())
    XCTAssertEqual(PlainPremiumSkin().titleLines(of: card.content, layout: try XCTUnwrap(card.layout)).count, 0)
    XCTAssertEqual(card.titleLabel?.accessibilityLabel, card.content.title)
  }

  // MARK: - Private

  private func laidOut(
    _ kind: PremiumCard.Kind, on screen: TestScreen, language: String = "en", skin: PremiumSkin = OneSizeSkin()
  ) -> (card: PremiumCardNode, scene: SKScene) {
    let texts = PremiumTextProviderStub(language: language)
    texts.premiumHasTerms = true
    let card = PremiumCard.make(
      kind, texts: PremiumTexts(provider: texts),
      prices: PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true),
      links: PremiumLinks(privacy: URL(string: "https://example.com/p"), terms: URL(string: "https://example.com/t")))
    let node = PremiumCardNode(card: card, skin: skin, isRightToLeft: PremiumTexts.isRightToLeft(language))
    let scene = SKScene(size: screen.metrics.sceneSize)
    scene.addChild(node)
    node.layout(with: screen.metrics)
    node.slideIn()
    return (node, scene)
  }

  /// What is on the card from its top to its bottom, around the card's middle.
  private func pieces(of card: PremiumCardNode) throws -> [CGRect] {
    try XCTUnwrap(card.titleLabel?.parent).children.map { $0.calculateAccumulatedFrame() }
  }

  private func fontSizes(of text: NSAttributedString) -> [CGFloat] {
    var sizes: [CGFloat] = []
    text.enumerateAttribute(.font, in: NSRange(location: 0, length: text.length)) { font, _, _ in
      if let size = (font as? UIFont)?.pointSize, sizes.last != size { sizes.append(size) }
    }
    return sizes
  }

  private func cardFrame(_ card: PremiumCardNode) -> CGRect {
    CGRect(
      x: card.cardCentre.x - card.cardSize.width / 2, y: card.cardCentre.y - card.cardSize.height / 2,
      width: card.cardSize.width, height: card.cardSize.height)
  }
}

private extension PremiumCard.Kind {
  var hasLinks: Bool { self == .start || self == .premium }
}

/// A skin whose cards are all as large as one popup, 472 by 588 on a screen of 1024 by 768, with
/// three squares over each title.
private final class OneSizeSkin: PlainPremiumSkin {

  /// `height` is the card's, in parts of the popup's.
  init(height: CGFloat = 1) {
    self.height = height
    super.init()
  }

  override func layout(for metrics: PremiumSceneMetrics) -> PremiumCardLayout {
    var layout = super.layout(for: metrics)
    let popup = CGSize(width: 472, height: 588)
    let scale = min((metrics.safeArea.width - 34) / popup.width, layout.maximumHeight / popup.height, 1.5)
    func size(_ design: CGFloat, least: CGFloat = 0) -> CGFloat { max(least, design * scale) }
    layout.cardWidth = size(popup.width)
    layout.height = size(popup.height) * height
    layout.isNarrow = true
    layout.isTitleUnderArtWide = true
    layout.isSingleButtonWide = true
    layout.padding = size(26)
    layout.paddingUnderLinks = size(8)
    layout.closeSide = PremiumCardLayout.minimumTarget
    layout.artHeight = size(88)
    layout.artToTitle = size(8)
    layout.titleSize = size(28, least: 16)
    layout.titleLineHeight = layout.titleSize * 1.2
    layout.titleToText = size(10)
    layout.textSize = size(20, least: 13)
    layout.textLineHeight = layout.textSize * 1.3
    layout.textToButtons = size(12)
    layout.textToButtonWithoutLinks = size(36)
    layout.buttonHeight = size(64, least: PremiumCardLayout.minimumTarget)
    layout.buttonTitleSize = size(24, least: 16)
    layout.buttonGap = size(14)
    layout.buttonsWidth = size(popup.width - 64)
    layout.termsGap = size(5)
    layout.termsSize = size(17, least: 12)
    layout.buttonsToLinks = size(4)
    return layout
  }

  override func art(for card: PremiumCard, height: CGFloat) -> SKNode? {
    SKSpriteNode(color: .orange, size: CGSize(width: height * 2, height: height))
  }

  private let height: CGFloat
}

/// A skin that letters a title's first line in capitals, and the others in a smaller size.
private final class TwoSizesSkin: PlainPremiumSkin {
  override func titleLines(of card: PremiumCard, layout: PremiumCardLayout) -> [PremiumTitleLine] {
    card.title.components(separatedBy: "\n").enumerated().map { index, line in
      let factor = index == 0 ? 1 : 0.7
      return PremiumTitleLine(
        text: line, font: font(for: .title, size: layout.titleSize * factor), color: color(for: .title),
        style: PremiumTextStyle(isCapitals: index == 0), lineHeight: layout.titleLineHeight * factor)
    }
  }
}
