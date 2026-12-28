// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// Where a line of text may end.
///
/// UIKit ends a line of Japanese, Korean or Chinese between any two characters: a title came out as
/// 創造 / 力 and as 7 / 日間.
enum PremiumLineBreaks {

  /// Whether UIKit could end a line of `text` inside a word.
  static func mayFallInsideAWord(of text: String) -> Bool {
    text.contains(where: \.isCJK)
  }

  /// `text` in the parts its lines are made of. At a space and after punctuation UIKit's own rules
  /// hold. Between two letters a line ends
  /// - in Korean nowhere: it writes a space between its words;
  /// - in Japanese where a phrase does, at a word that follows hiragana: 創造力と / 無限の / 遊びを;
  /// - in Chinese after each word.
  ///
  /// A number stays with what it counts: 7日間, 14の場面, 7 天.
  static func parts(of text: String) -> [String] {
    let string = text as NSString
    let phraseStarts = phraseStarts(in: string)
    let units = CFStringTokenizerCreate(
      nil, string, CFRange(location: 0, length: string.length), kCFStringTokenizerUnitLineBreak, nil)
    var parts: [String] = []
    while !CFStringTokenizerAdvanceToNextToken(units).isEmpty {
      let range = CFStringTokenizerGetCurrentTokenRange(units)
      let unit = string.substring(with: NSRange(location: range.location, length: range.length))
      if let last = parts.last, let next = unit.first, last.belongs(with: next), !phraseStarts.contains(range.location) {
        parts[parts.count - 1] += unit
      } else {
        parts.append(unit)
      }
    }
    return parts
  }

  // MARK: - Private

  /// The words of `text` that may start a line although no space or punctuation stands before them.
  private static func phraseStarts(in text: NSString) -> Set<Int> {
    let isJapanese = (text as String).contains { $0.isHiragana || $0.isKatakana }
    var starts: Set<Int> = []
    var last: NSRange?
    // Whether the last word is a number, or の after one.
    var counts = false
    text.enumerateSubstrings(in: NSRange(location: 0, length: text.length), options: .byWords) { word, range, _, _ in
      // iOS lists the spaces of a Chinese text too.
      guard let word, word != " " else { return }
      defer {
        last = range
        counts = word.allSatisfy(\.isNumber) || (counts && word == "の")
      }
      guard let last, NSMaxRange(last) == range.location, !counts else { return }
      let before = text.substring(with: last)
      if before.contains(where: \.isHangul) || word.contains(where: \.isHangul) { return }
      if isJapanese {
        // お and ご go with the word they make polite: 無料で / お試しください.
        let followsHiragana = before.last?.isHiragana == true && !before.isPolitePrefix
        guard followsHiragana, word.first?.isHiragana == false || word.isPolitePrefix else { return }
      }
      starts.insert(range.location)
    }
    return starts
  }
}

private extension String {
  var isPolitePrefix: Bool { self == "お" || self == "ご" }

  /// Whether UIKit could end a line between the two inside a phrase: between two letters or digits,
  /// one of them of these scripts, between a number and these scripts with a space between them, or
  /// between a bracket and the hiragana after it, 」 and を.
  func belongs(with next: Character) -> Bool {
    guard let last else { return false }
    if last == " " { return dropLast().last?.isNumber == true && next.isCJK }
    if next.isHiragana, "」』）】".contains(last) { return true }
    return (last.isCJK || next.isCJK) && (last.isLetter || last.isNumber) && (next.isLetter || next.isNumber)
  }
}

private extension Character {
  var isHiragana: Bool { isIn(0x3041...0x309F) }
  /// With ー, which lengthens a vowel, and the half-width letters.
  var isKatakana: Bool { isIn(0x30A1...0x30FA) || isIn(0x30FC...0x30FF) || isIn(0xFF66...0xFF9F) }
  var isHangul: Bool { isIn(0xAC00...0xD7A3) || isIn(0x1100...0x11FF) || isIn(0x3130...0x318F) }
  /// 々 repeats the ideograph before it.
  var isCJK: Bool {
    isHiragana || isKatakana || isHangul || self == "々" || unicodeScalars.first?.properties.isIdeographic == true
  }

  private func isIn(_ scalars: ClosedRange<UInt32>) -> Bool {
    unicodeScalars.first.map { scalars.contains($0.value) } ?? false
  }
}
