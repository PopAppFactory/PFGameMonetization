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

  /// "конфиденциальности" alone is wider than a third of the card.
  func testALongWordGivesTheFirstLinkALineOfItsOwn() throws {
    let (card, scene) = laidOut(.start, on: .iPhonePortrait, language: "ru")
    let frames = try links.map { try frame(of: $0, on: card, in: scene) }
    XCTAssertEqual(frames[0].midX, card.cardCentre.x, accuracy: 0.5)
    XCTAssertGreaterThan(frames[0].minY + 0.5, frames[1].maxY)
    XCTAssertEqual(frames[1].midY, frames[2].midY, accuracy: 0.5)
    XCTAssertLessThan(frames[1].maxX, frames[2].minX)
  }

  func testTheLinksMirrorInARightToLeftLanguage() throws {
    let (card, scene) = laidOut(.start, on: .iPhonePortrait, language: "ar")
    let frames = try links.map { try frame(of: $0, on: card, in: scene) }
    XCTAssertGreaterThan(frames[0].minX, frames[1].maxX)
    XCTAssertGreaterThan(frames[1].minX, frames[2].maxX)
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
    let card = PremiumCard.make(
      kind, texts: PremiumTexts(provider: PremiumTextProviderStub(language: language)),
      prices: PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true),
      links: PremiumLinks(privacy: URL(string: "https://example.com/p"), terms: URL(string: "https://example.com/t")))
    let node = PremiumCardNode(card: card, skin: skin, isRightToLeft: PremiumTexts.isRightToLeft(language))
    let scene = SKScene(size: screen.metrics.sceneSize)
    scene.addChild(node)
    node.layout(with: screen.metrics)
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
