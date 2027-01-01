// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationCore
@testable import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import XCTest

@MainActor
final class PremiumTextBlockTests: XCTestCase {

  /// Two or three lines at 500 points, in scripts Avenir Next and Georgia lack, and in one they have.
  private let texts = [
    "en": "Premium access is no longer active, unlock it to keep going",
    "ja": "プレミアムアクセスは終了しました。続けるには購入してください",
    "ko": "프리미엄 이용이 종료되었습니다 계속하려면 구매하세요",
    "zh-Hans": "高级版访问权限已结束，请购买后继续使用全部内容",
    "ar": "انتهى الوصول إلى النسخة المميزة، افتح كل شيء للمتابعة",
  ]

  func testTheLabelDrawsNoTallerThanItIsMeasured() throws {
    for name in ["AvenirNext-Bold", "Georgia-Bold"] {
      let font = try XCTUnwrap(UIFont(name: name, size: 44))
      for (language, text) in texts {
        let block = block(text, font: font, isRightToLeft: language == "ar")
        XCTAssertGreaterThan(block.lineCount(width: 500), 1, "\(name) \(language)")
        // SpriteKit pads a label's frame by a point or so on each side.
        XCTAssertEqual(
          block.label(width: 500).frame.height, block.size(width: 500).height, accuracy: 3, "\(name) \(language)")
      }
    }
  }

  /// On every screen, the titles the catalogue holds and four an app words.
  func testATitleIsDrawnWholeAndNoLineEndsInsideAWord() throws {
    let titles = [
      "Premium：創造力と無限の遊びを解き放とう", "Premiumを7日間無料でお試しください",
      "Premium: 14개 장면과 끝없는 숨바꼭질", "Premium：解锁创造力与无限游戏",
    ] + ["ja", "ko", "zh-Hans"].flatMap { language -> [String] in
      let texts = PremiumTexts(provider: PremiumTextProviderStub(language: language))
      return [.endedTitle, .pendingTitle, .offlineTitle].map { texts.text($0) }
    }
    for (shorterSide, safeArea) in screens {
      let layout = PremiumCardLayout.standard(shorterSide: shorterSide, safeArea: safeArea)
      for name in ["AvenirNext-Bold", "Georgia-Bold"] {
        let font = try XCTUnwrap(UIFont(name: name, size: layout.titleSize))
        for title in titles {
          let block = PremiumTextBlock(
            text: title, font: font, color: .black, lineHeight: layout.titleLineHeight, isRightToLeft: false)
          let lines = try drawnLines(of: block, width: block.balancedWidth(upTo: layout.titleWidth))
          var left = PremiumLineBreaks.parts(of: title)[...]
          for line in lines {
            var parts = ""
            while parts.trimmingCharacters(in: .whitespaces).count < line.count, let part = left.popFirst() { parts += part }
            XCTAssertEqual(parts.trimmingCharacters(in: .whitespaces), line, "\(shorterSide) \(name): \(lines)")
          }
          XCTAssertTrue(left.isEmpty, "\(shorterSide) \(name) \(title): \(lines)")
        }
      }
    }
  }

  func testTheLabelSaysTheTextWithoutItsLineEnds() {
    let block = block("Premiumを7日間無料でお試しください", font: .systemFont(ofSize: 44))
    let label = block.label(width: 500)
    XCTAssertEqual(label.attributedText?.string, "Premiumを7日間無料で\nお試しください")
    XCTAssertEqual(label.accessibilityLabel, "Premiumを7日間無料でお試しください")
  }

  func testOnlyTheLettersTheFontLacksChangeFont() throws {
    let font = try XCTUnwrap(UIFont(name: "AvenirNext-Bold", size: 44))
    let block = block("Premium プレミアム", font: font)
    XCTAssertEqual(block.attributed.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, font)
    let fallback = try XCTUnwrap(block.attributed.attribute(.font, at: 8, effectiveRange: nil) as? UIFont)
    XCTAssertNotEqual(fallback.familyName, font.familyName)
    XCTAssertEqual(fallback.pointSize, 44)
  }

  // MARK: - Styles

  func testCapitalsAreDrawnAndTheTextIsSaidAsItIsWritten() {
    let block = block("Try it free for 7 days", style: PremiumTextStyle(isCapitals: true))
    let label = block.label(width: 500)
    XCTAssertEqual(label.attributedText?.string, "TRY IT FREE FOR 7 DAYS")
    XCTAssertEqual(label.accessibilityLabel, "Try it free for 7 days")
    // ß becomes two letters: the lines are measured on what is drawn.
    let german = self.block("Schließen und weiterspielen", style: PremiumTextStyle(isCapitals: true))
    XCTAssertEqual(german.size(width: 1000).width, self.block("SCHLIESSEN UND WEITERSPIELEN").size(width: 1000).width, accuracy: 1)
  }

  func testLetterSpacingWidensALineByASpaceBetweenEachTwoLetters() {
    let text = "Premium"
    let plain = block(text).size(width: 1000).width
    let spaced = block(text, style: PremiumTextStyle(tracking: 0.1)).size(width: 1000).width
    XCTAssertEqual(spaced - plain, 44 * 0.1 * CGFloat(text.count - 1), accuracy: 1.5)
  }

  func testAnArabicTextTakesNoLetterSpacing() {
    let text = "سياسة الخصوصية"
    XCTAssertEqual(
      block(text, isRightToLeft: true, style: PremiumTextStyle(tracking: 0.1)).attributed,
      block(text, isRightToLeft: true).attributed)
  }

  func testTheUnderlineRunsUnderTheWholeText() {
    var range = NSRange()
    let text = block("Privacy Policy", style: PremiumTextStyle(isUnderlined: true)).attributed
    XCTAssertEqual(text.attribute(.underlineStyle, at: 0, effectiveRange: &range) as? Int, NSUnderlineStyle.single.rawValue)
    XCTAssertEqual(range, NSRange(location: 0, length: text.length))
  }

  func testACardTakesTheSkinsStyles() throws {
    let card = PremiumCardNode(
      card: PremiumCard.make(
        .start, texts: PremiumTexts(provider: PremiumTextProviderStub(language: "en")),
        prices: PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true),
        links: PremiumLinks(privacy: URL(string: "https://example.com/p"), terms: nil)),
      skin: StyledSkin(), isRightToLeft: false)
    card.layout(with: TestScreen.iPhone.metrics)
    let title = try XCTUnwrap(card.buttonTitleLabels[.choose(.monthly)]?.attributedText)
    XCTAssertEqual(title.string, "$1.99 / MONTH")
    XCTAssertNotNil(title.attribute(.kern, at: 0, effectiveRange: nil))
    XCTAssertEqual(card.controls[.choose(.monthly)]?.accessibilityLabel, "$1.99 / month")
    let link = try XCTUnwrap(card.controls[.privacy]?.children.compactMap { ($0 as? SKLabelNode)?.attributedText }.first)
    XCTAssertEqual(link.string, "Privacy Policy")
    XCTAssertNotNil(link.attribute(.underlineStyle, at: 0, effectiveRange: nil))
  }

  /// The shorter side and the safe area of a 13-inch and an 11-inch iPad, an iPad mini, an open
  /// iPhone Duo, an iPhone Pro Max and an iPhone SE, held sideways.
  private let screens: [(CGFloat, CGSize)] = [
    (1032, CGSize(width: 1376, height: 1012)), (820, CGSize(width: 1180, height: 800)),
    (744, CGSize(width: 1133, height: 724)), (669, CGSize(width: 951, height: 635)),
    (440, CGSize(width: 832, height: 420)), (375, CGSize(width: 667, height: 375)),
  ]

  /// The lines the label draws. SpriteKit sets its text anew in the size it has measured, and draws
  /// none that falls below it.
  private func drawnLines(of block: PremiumTextBlock, width: CGFloat) throws -> [String] {
    let text = try XCTUnwrap(block.label(width: width).attributedText)
    let size = block.size(width: width)
    let frame = CTFramesetterCreateFrame(
      CTFramesetterCreateWithAttributedString(text), CFRange(location: 0, length: 0),
      CGPath(rect: CGRect(x: 0, y: 0, width: size.width, height: size.height + 2), transform: nil), nil)
    return (CTFrameGetLines(frame) as? [CTLine] ?? []).map(CTLineGetStringRange).map {
      (text.string as NSString).substring(with: NSRange(location: $0.location, length: $0.length))
        .trimmingCharacters(in: .whitespacesAndNewlines)
    }
  }

  private func block(
    _ text: String, font: UIFont = .systemFont(ofSize: 44), isRightToLeft: Bool = false, style: PremiumTextStyle = .plain
  ) -> PremiumTextBlock {
    PremiumTextBlock(text: text, font: font, color: .black, lineHeight: 52, isRightToLeft: isRightToLeft, style: style)
  }
}

/// Spaced capitals on the buttons, and underlined links.
private final class StyledSkin: PlainPremiumSkin {
  override func style(for role: PremiumTextRole) -> PremiumTextStyle {
    switch role {
    case .title, .button: PremiumTextStyle(tracking: 0.04, isCapitals: true)
    case .link: PremiumTextStyle(isUnderlined: true)
    case .text, .terms: .plain
    }
  }
}
