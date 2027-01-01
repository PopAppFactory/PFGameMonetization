// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import XCTest

/// The cards on a phone held upright: what stands under what, and what shares a line.
@MainActor
final class PremiumNarrowCardTests: XCTestCase {

  private let links: [PremiumCardAction] = [.privacy, .terms, .restore]

  func testTheThreeLinksShareALineInEqualParts() throws {
    for screen in [TestScreen.iPhonePortrait, .iPhoneSEPortrait] {
      let (card, scene) = laidOut(.start, on: screen)
      let frames = try links.map { try frame(of: $0, on: card, in: scene) }
      XCTAssertEqual(Set(frames.map(\.midY)).count, 1, "\(screen)")
      XCTAssertEqual(Set(frames.map(\.width)).count, 1, "\(screen)")
      XCTAssertLessThan(frames[0].maxX, frames[1].minX, "\(screen)")
      XCTAssertLessThan(frames[1].maxX, frames[2].minX, "\(screen)")
      XCTAssertEqual(frames[1].midX, card.cardCentre.x, accuracy: 0.5, "\(screen)")
    }
  }

  /// "Datenschutzrichtlinie" is wider than a third of the card, and so is "конфиденциальности" even in
  /// small type.
  func testALongWordGetsTheRoomItNeedsAndTheOtherLinksShareTheRest() throws {
    let cases: [(TestScreen, String, PremiumSkin)] = [
      (.iPhonePortrait, "de", PlainPremiumSkin()), (.iPhoneSEPortrait, "de", PlainPremiumSkin()),
      (.iPhonePortrait, "ru", SmallLinksSkin()),
    ]
    for (screen, language, skin) in cases {
      let (card, scene) = laidOut(.start, on: screen, language: language, skin: skin)
      let tag = "\(screen) in \(language)"
      let layout = try XCTUnwrap(card.layout)
      let frames = try links.map { try frame(of: $0, on: card, in: scene) }
      XCTAssertEqual(Set(frames.map(\.midY)).count, 1, tag)
      let third = (layout.textWidth - 16) / 3
      XCTAssertGreaterThan(frames[0].width, third, tag)
      XCTAssertLessThan(frames[1].width, third, tag)
      XCTAssertEqual(frames[1].minX - frames[0].maxX, 8, accuracy: 0.5, tag)
      XCTAssertEqual(frames[2].minX - frames[1].maxX, 8, accuracy: 0.5, tag)
      XCTAssertEqual((frames[0].minX + frames[2].maxX) / 2, card.cardCentre.x, accuracy: 0.5, tag)
      XCTAssertEqual(frames[2].maxX - frames[0].minX, layout.textWidth, accuracy: 3, tag)
      for link in links { XCTAssertLessThan(try label(of: link, on: card).frame.height, layout.termsLineHeight * 2.5, tag) }
    }
  }

  /// The longest words of the three Russian links have no room side by side.
  func testLongWordsWithoutRoomGiveTheFirstLinkALineOfItsOwn() throws {
    let (card, scene) = laidOut(.start, on: .iPhonePortrait, language: "ru")
    let frames = try links.map { try frame(of: $0, on: card, in: scene) }
    XCTAssertEqual(frames[0].midX, card.cardCentre.x, accuracy: 0.5)
    XCTAssertGreaterThan(frames[0].minY + 0.5, frames[1].maxY)
    XCTAssertEqual(frames[1].midY, frames[2].midY, accuracy: 0.5)
    XCTAssertLessThan(frames[1].maxX, frames[2].minX)
  }

  func testTheLinksMirrorInARightToLeftLanguage() throws {
    for skin in [PlainPremiumSkin(), OneLineSkin()] {
      let (card, scene) = laidOut(.start, on: .iPhonePortrait, language: "ar", skin: skin)
      let frames = try links.map { try frame(of: $0, on: card, in: scene) }
      XCTAssertGreaterThan(frames[0].minX + 0.5, frames[1].maxX)
      XCTAssertGreaterThan(frames[1].minX + 0.5, frames[2].maxX)
    }
  }

  /// On the smallest phone the type stops at its least size, and the line runs a little wider than the
  /// buttons.
  func testLinksOnOneLineAreAsWideAsTheButtonsWithADotBetweenTwo() throws {
    for screen in [TestScreen.iPhonePortrait, .iPhoneSEPortrait] {
      let (card, scene) = laidOut(.start, on: screen, skin: OneLineSkin())
      let layout = try XCTUnwrap(card.layout)
      let labels = try links.map { try label(of: $0, on: card) }
      let size = try pointSize(labels[0])
      XCTAssertLessThan(size, layout.termsSize, "\(screen)")
      XCTAssertEqual(size > PremiumCardLayout.smallestLink, screen == .iPhonePortrait, "\(screen)")
      let words = labels.map { $0.rect(size: $0.frame.size, in: scene) }
      XCTAssertEqual(Set(words.map(\.midY)).count, 1, "\(screen)")
      for word in words { XCTAssertLessThan(word.height, size * 1.6, "\(screen)") }
      let length = words[2].maxX - words[0].minX
      if screen == .iPhonePortrait {
        XCTAssertEqual(length, layout.buttonsWidth, accuracy: 4)
      } else {
        XCTAssertGreaterThan(length, layout.buttonsWidth)
        XCTAssertLessThan(length, layout.cardWidth - 16 + 3)
      }
      XCTAssertEqual((words[0].minX + words[2].maxX) / 2, card.cardCentre.x, accuracy: 1, "\(screen)")
      let frames = try links.map { try frame(of: $0, on: card, in: scene) }
      XCTAssertEqual(frames[0].maxX, frames[1].minX, accuracy: 0.5, "a finger between two links finds one")
      XCTAssertEqual(frames[1].maxX, frames[2].minX, accuracy: 0.5, "a finger between two links finds one")
      let row = try XCTUnwrap(card.controls[.privacy]?.parent)
      XCTAssertEqual(row.children.filter { $0 is SKLabelNode }.count, 2, "\(screen)")
    }
  }

  /// The smallest type is still too long for a phone of 320 points, and for most languages.
  func testLinksTooLongForOneLineShareTheCardInColumns() throws {
    let zoomed = PremiumSceneMetrics(
      sceneSize: CGSize(width: 320, height: 568), safeArea: CGRect(x: 0, y: 0, width: 320, height: 568))
    for (metrics, language) in [(zoomed, "en"), (TestScreen.iPhonePortrait.metrics, "ru")] {
      let frames = [PlainPremiumSkin(), OneLineSkin()].map { skin in
        let (card, scene) = laidOut(.start, on: metrics, language: language, skin: skin)
        return links.compactMap { try? frame(of: $0, on: card, in: scene) }
      }
      XCTAssertEqual(frames[0].count, 3)
      XCTAssertEqual(frames[0], frames[1], language)
    }
  }

  private func label(of action: PremiumCardAction, on card: PremiumCardNode) throws -> SKLabelNode {
    try XCTUnwrap(card.controls[action]?.children.lazy.compactMap { $0 as? SKLabelNode }.first)
  }

  private func pointSize(_ label: SKLabelNode) throws -> CGFloat {
    try XCTUnwrap(label.attributedText?.attribute(.font, at: 0, effectiveRange: nil) as? UIFont).pointSize
  }

  /// In each of the package's languages: no text runs over its button or link, off the card, or into
  /// another control.
  func testEveryLanguageFits() throws {
    for language in PremiumTexts.catalogueLanguages {
      for screen in [TestScreen.iPhonePortrait, .iPhoneSEPortrait] {
        for kind in PremiumCard.Kind.allCases {
          let (card, scene) = laidOut(kind, on: screen, language: language)
          let tag = "\(kind) on \(screen) in \(language)"
          XCTAssertTrue(screen.metrics.safeArea.insetBy(dx: -0.5, dy: -0.5).contains(cardFrame(card)), tag)
          let frames = card.controls.map { action, button in
            (action, button.rect(size: button.size, in: scene), button)
          }
          for (action, frame, button) in frames {
            XCTAssertGreaterThanOrEqual(frame.height, 44, "\(tag): \(action)")
            XCTAssertTrue(cardFrame(card).contains(frame), "\(tag): \(action)")
            for label in button.children.compactMap({ $0 as? SKLabelNode }) {
              // SpriteKit pads a label's frame by a point or so on each side.
              XCTAssertLessThanOrEqual(label.frame.width, frame.width + 3, "\(tag): \(action)")
            }
            for (other, otherFrame, _) in frames where other != action {
              XCTAssertFalse(frame.insetBy(dx: 0.5, dy: 0.5).intersects(otherFrame), "\(tag): \(action) on \(other)")
            }
          }
        }
      }
    }
  }

  /// "Subscription is pending user action" takes three lines beside the close icon.
  func testATitleUnderArtIsAsWideAsTheParagraphAndOneBesideTheCloseIconClearsIt() throws {
    for (art, lines) in [(true, 2), (false, 3)] {
      var card = PremiumCard.make(
        .pending, texts: PremiumTexts(provider: PremiumTextProviderStub(language: "en")), prices: nil,
        links: PremiumLinks(privacy: nil, terms: nil))
      card.showsArt = art
      let node = PremiumCardNode(card: card, skin: WideArtSkin(ratio: 3), isRightToLeft: false)
      node.layout(with: TestScreen.iPhonePortrait.metrics)
      let layout = try XCTUnwrap(node.layout)
      let title = try XCTUnwrap(node.titleLabel).frame
      XCTAssertEqual((title.height / layout.titleLineHeight).rounded(), CGFloat(lines), "art \(art)")
      XCTAssertLessThanOrEqual(title.width, (art ? layout.textWidth : layout.titleWidth) + 3, "art \(art)")
    }
  }

  func testArtThatWouldRunUnderTheCloseIconComesOutLower() throws {
    for (screen, ratio) in [(TestScreen.iPhonePortrait, CGFloat(5)), (.iPhonePortrait, 1), (.iPad11, 5)] {
      let skin = WideArtSkin(ratio: ratio)
      let (card, scene) = laidOut(.start, on: screen, skin: skin)
      let layout = try XCTUnwrap(card.layout)
      let art = try XCTUnwrap(card.artNode as? SKSpriteNode)
      let close = try XCTUnwrap(card.closeButton)
      XCTAssertLessThanOrEqual(art.rect(size: art.size, in: scene).maxX, close.rect(size: close.size, in: scene).minX)
      if screen == .iPhonePortrait, ratio == 5 {
        XCTAssertLessThan(art.size.height, layout.artHeight)
        XCTAssertEqual(art.size.width, layout.cardWidth - 100, accuracy: ratio)
      } else {
        XCTAssertEqual(art.size.height, layout.artHeight)
      }
    }
  }

  // MARK: - Private

  private func laidOut(
    _ kind: PremiumCard.Kind, on screen: TestScreen, language: String = "en", skin: PremiumSkin = PlainPremiumSkin()
  ) -> (card: PremiumCardNode, scene: SKScene) {
    laidOut(kind, on: screen.metrics, language: language, skin: skin)
  }

  private func laidOut(
    _ kind: PremiumCard.Kind, on metrics: PremiumSceneMetrics, language: String, skin: PremiumSkin
  ) -> (card: PremiumCardNode, scene: SKScene) {
    let card = PremiumCard.make(
      kind, texts: PremiumTexts(provider: PremiumTextProviderStub(language: language)),
      prices: PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true),
      links: PremiumLinks(privacy: URL(string: "https://example.com/p"), terms: URL(string: "https://example.com/t")))
    let node = PremiumCardNode(card: card, skin: skin, isRightToLeft: PremiumTexts.isRightToLeft(language))
    let scene = SKScene(size: metrics.sceneSize)
    scene.addChild(node)
    node.layout(with: metrics)
    node.slideIn()
    return (node, scene)
  }

  private func frame(of action: PremiumCardAction, on card: PremiumCardNode, in scene: SKScene) throws -> CGRect {
    let button = try XCTUnwrap(card.controls[action])
    return button.rect(size: button.size, in: scene)
  }

  private func cardFrame(_ card: PremiumCardNode) -> CGRect {
    CGRect(
      x: card.cardCentre.x - card.cardSize.width / 2, y: card.cardCentre.y - card.cardSize.height / 2,
      width: card.cardSize.width, height: card.cardSize.height)
  }
}

/// A skin whose art is `ratio` times as wide as it is tall.
private final class WideArtSkin: PlainPremiumSkin {
  init(ratio: CGFloat) {
    self.ratio = ratio
    super.init()
  }

  override func art(height: CGFloat) -> SKNode? {
    SKSpriteNode(color: .orange, size: CGSize(width: height * ratio, height: height))
  }

  private let ratio: CGFloat
}

/// A skin that keeps the links of a narrow card on one line.
private final class OneLineSkin: PlainPremiumSkin {
  override func layout(for metrics: PremiumSceneMetrics) -> PremiumCardLayout {
    var layout = super.layout(for: metrics)
    layout.linksStayOnOneLine = true
    return layout
  }
}

/// A skin with the links of a narrow card in its smallest type.
private final class SmallLinksSkin: PlainPremiumSkin {
  override func layout(for metrics: PremiumSceneMetrics) -> PremiumCardLayout {
    var layout = super.layout(for: metrics)
    layout.termsSize = PremiumCardLayout.smallestLink
    return layout
  }
}
