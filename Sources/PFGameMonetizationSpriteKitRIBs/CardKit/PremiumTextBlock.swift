// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import SpriteKit
import UIKit

/// A centred block of text: measured with UIKit, drawn by an `SKLabelNode` at the same width, so
/// the card is laid out from sizes it can test without a screen.
struct PremiumTextBlock {
  /// The text as it is written, which VoiceOver reads.
  let text: String
  let lineHeight: CGFloat
  /// The text as it is drawn, with its font, style and colour, before it wraps.
  let attributed: NSAttributedString

  init(
    text: String, font: UIFont, color: UIColor, lineHeight: CGFloat, isRightToLeft: Bool,
    style textStyle: PremiumTextStyle = .plain
  ) {
    self.text = text
    self.lineHeight = lineHeight
    let drawn = textStyle.isCapitals ? text.uppercased(with: .current) : text
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    style.minimumLineHeight = lineHeight
    style.maximumLineHeight = lineHeight
    style.baseWritingDirection = isRightToLeft ? .rightToLeft : .leftToRight
    style.lineBreakMode = .byWordWrapping
    let attributed = NSMutableAttributedString(string: drawn, attributes: [
      .font: font,
      .foregroundColor: color,
      .paragraphStyle: style,
    ])
    if textStyle.tracking != 0, !isRightToLeft, attributed.length > 1 {
      // None after the last letter, or a line would stand half a space off its middle.
      attributed.addAttribute(
        .kern, value: font.pointSize * textStyle.tracking, range: NSRange(location: 0, length: attributed.length - 1))
    }
    if textStyle.isUnderlined {
      attributed.addAttribute(
        .underlineStyle, value: NSUnderlineStyle.single.rawValue, range: NSRange(location: 0, length: attributed.length))
    }
    let ranges = Self.rangesOfLooseFallback(in: drawn, font: font)
    if !ranges.isEmpty {
      let system = UIFont.systemFont(ofSize: font.pointSize, weight: Self.weight(of: font))
      for range in ranges { attributed.addAttribute(.font, value: system, range: range) }
    }
    self.attributed = attributed
    var end = 0
    parts = PremiumLineBreaks.parts(of: drawn).map { part in
      defer { end += part.utf16.count }
      return NSRange(location: end, length: part.utf16.count)
    }
  }

  /// The text's size when it wraps at `width`.
  func size(width: CGFloat) -> CGSize {
    let rect = wrapped(at: width).boundingRect(
      with: CGSize(width: width, height: .greatestFiniteMagnitude),
      options: [.usesLineFragmentOrigin, .usesFontLeading],
      context: nil)
    return CGSize(width: ceil(rect.width), height: ceil(max(rect.height, lineHeight)))
  }

  func lineCount(width: CGFloat) -> Int {
    max(1, Int((size(width: width).height / lineHeight).rounded()))
  }

  /// Whether the text stands on at most `lines` lines of `width`, with every word whole.
  func fits(width: CGFloat, lines: Int) -> Bool {
    longestPart <= width && lineCount(width: width) <= lines
  }

  /// The width of the longest word, or in Japanese and Chinese of the longest part that no line ends in.
  var longestPart: CGFloat { parts.map(lineWidth(of:)).max() ?? 0 }

  /// The narrowest width, up to `width`, that keeps the text on as few lines as `width` does, and
  /// every word whole: the lines come out near one length, with no word left alone on the last.
  func balancedWidth(upTo width: CGFloat) -> CGFloat {
    let lines = lineCount(width: width)
    guard lines > 1 else { return min(width, size(width: width).width) }
    var low = min(width, max(width / CGFloat(lines), longestPart))
    var high = width
    while high - low > 2 {
      let middle = (low + high) / 2
      if lineCount(width: middle) <= lines { high = middle } else { low = middle }
    }
    return ceil(high)
  }

  /// A label of the text wrapped at `width`, centred on its origin.
  @MainActor
  func label(width: CGFloat) -> PremiumSpokenLabel {
    let label = PremiumSpokenLabel()
    label.spoken = text
    label.attributedText = wrapped(at: width)
    label.numberOfLines = 0
    label.lineBreakMode = .byWordWrapping
    label.preferredMaxLayoutWidth = width + 1
    label.horizontalAlignmentMode = .center
    label.verticalAlignmentMode = .center
    return label
  }

  // MARK: - Private

  /// The parts of the text a line is made of. No line ends inside one that fits.
  private let parts: [NSRange]

  /// The text with the line ends it gets at `width`, where UIKit could end a line inside a word. Word
  /// joiners inside the words would not do: with them iOS measures a Japanese line narrower than it
  /// sets it, and the label cuts off the last line.
  private func wrapped(at width: CGFloat) -> NSAttributedString {
    guard PremiumLineBreaks.mayFallInsideAWord(of: attributed.string) else { return attributed }
    var starts: [Int] = []
    var line = NSRange(location: 0, length: 0)
    for part in parts {
      let longer = NSUnionRange(line, part)
      if line.length > 0, lineWidth(of: longer) > width {
        starts.append(part.location)
        line = part
      } else {
        line = longer
      }
    }
    let wrapped = NSMutableAttributedString(attributedString: attributed)
    for start in starts.reversed() {
      let space = wrapped.mutableString.character(at: start - 1) == Self.space ? 1 : 0
      wrapped.replaceCharacters(in: NSRange(location: start - space, length: space), with: "\n")
    }
    return wrapped
  }

  /// The width of a part of the text on one line, without the space the line ends at.
  private func lineWidth(of range: NSRange) -> CGFloat {
    let line = attributed.attributedSubstring(from: range)
    guard line.string.utf16.last == Self.space else { return line.size().width }
    return line.attributedSubstring(from: NSRange(location: 0, length: line.length - 1)).size().width
  }

  private static let space = UInt16(0x20)

  /// The parts of `text` that `font` lacks and that iOS would set in a font with more leading, such
  /// as Hiragino for Japanese. An `SKLabelNode` adds that leading between two lines, over the
  /// paragraph's line height, so the text would run into what stands under it. The system font sets
  /// the same scripts without it.
  private static func rangesOfLooseFallback(in text: String, font: UIFont) -> [NSRange] {
    let string = text as NSString
    var ranges: [NSRange] = []
    string.enumerateSubstrings(
      in: NSRange(location: 0, length: string.length), options: .byComposedCharacterSequences
    ) { character, range, _, _ in
      guard let character else { return }
      let drawn = CTFontCreateForString(font, character as CFString, CFRange(location: 0, length: range.length))
      guard CTFontGetLeading(drawn) > CTFontGetLeading(font) else { return }
      if let last = ranges.last, NSMaxRange(last) == range.location {
        ranges[ranges.count - 1].length += range.length
      } else {
        ranges.append(range)
      }
    }
    return ranges
  }

  private static func weight(of font: UIFont) -> UIFont.Weight {
    let traits = font.fontDescriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any]
    return (traits?[.weight] as? CGFloat).map(UIFont.Weight.init(rawValue:)) ?? .regular
  }
}
