// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

@testable import PFGameMonetizationSpriteKitRIBs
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

  func testOnlyTheLettersTheFontLacksChangeFont() throws {
    let font = try XCTUnwrap(UIFont(name: "AvenirNext-Bold", size: 44))
    let block = block("Premium プレミアム", font: font)
    XCTAssertEqual(block.attributed.attribute(.font, at: 0, effectiveRange: nil) as? UIFont, font)
    let fallback = try XCTUnwrap(block.attributed.attribute(.font, at: 8, effectiveRange: nil) as? UIFont)
    XCTAssertNotEqual(fallback.familyName, font.familyName)
    XCTAssertEqual(fallback.pointSize, 44)
  }

  private func block(_ text: String, font: UIFont, isRightToLeft: Bool = false) -> PremiumTextBlock {
    PremiumTextBlock(text: text, font: font, color: .black, lineHeight: 52, isRightToLeft: isRightToLeft)
  }
}
