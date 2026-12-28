// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

@testable import PFGameMonetizationSpriteKitRIBs
import XCTest

final class PremiumLineBreaksTests: XCTestCase {

  func testALineOfJapaneseEndsWhereAPhraseDoes() {
    XCTAssertEqual(parts(of: "Premiumを7日間無料でお試しください"), ["Premiumを", "7日間無料で", "お試しください"])
    XCTAssertEqual(parts(of: "Premium：創造力と無限の遊びを解き放とう"), ["Premium：", "創造力と", "無限の", "遊びを", "解き放とう"])
    XCTAssertEqual(parts(of: "14の場面と終わらないかくれんぼ"), ["14の場面と", "終わらないかくれんぼ"])
    XCTAssertEqual(parts(of: "「自由に遊ぶ」を解放しましょう。"), ["「自由に", "遊ぶ」を", "解放しましょう。"])
  }

  func testALineOfKoreanEndsAtASpace() {
    XCTAssertEqual(parts(of: "Premium을 7일 동안 무료로 체험해 보세요"), ["Premium을", "7일", "동안", "무료로", "체험해", "보세요"])
    XCTAssertEqual(parts(of: "14개 장면과 끝없는 숨바꼭질"), ["14개", "장면과", "끝없는", "숨바꼭질"])
  }

  func testALineOfChineseEndsAfterAWord() {
    XCTAssertEqual(parts(of: "Premium：解锁创造力与无限游戏"), ["Premium：", "解锁", "创造力", "与", "无限", "游戏"])
    XCTAssertEqual(parts(of: "找出七个外星人。"), ["找", "出", "七个", "外星人。"])
    XCTAssertEqual(parts(of: "免费试用 Premium 7 天"), ["免费", "试用", "Premium", "7 天"])
  }

  func testUIKitWrapsATextInAnyOtherScript() {
    for text in ["", "Try Premium free for 7 days", "Попробуйте 7 дней бесплатно", "جرّب بريميوم مجانًا لمدة 7 أيام"] {
      XCTAssertFalse(PremiumLineBreaks.mayFallInsideAWord(of: text), text)
    }
    for text in ["創造力", "7日間", "かくれんぼ", "프리미엄", "解锁"] {
      XCTAssertTrue(PremiumLineBreaks.mayFallInsideAWord(of: text), text)
    }
  }

  /// The parts of the text, without the space a line ends at.
  private func parts(of text: String) -> [String] {
    let parts = PremiumLineBreaks.parts(of: text)
    XCTAssertEqual(parts.joined(), text)
    return parts.map { $0.trimmingCharacters(in: .whitespaces) }
  }
}
