// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import SpriteKit
import UIKit

/// A centred block of text: measured with UIKit, drawn by an `SKLabelNode` at the same width, so
/// the card is laid out from sizes it can test without a screen.
struct PremiumTextBlock {
  let lineHeight: CGFloat
  /// The text as the label draws it.
  let attributed: NSAttributedString

  init(text: String, font: UIFont, color: UIColor, lineHeight: CGFloat, isRightToLeft: Bool) {
    self.lineHeight = lineHeight
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    style.minimumLineHeight = lineHeight
    style.maximumLineHeight = lineHeight
    style.baseWritingDirection = isRightToLeft ? .rightToLeft : .leftToRight
    style.lineBreakMode = .byWordWrapping
    let attributed = NSMutableAttributedString(string: text, attributes: [
      .font: font,
      .foregroundColor: color,
      .paragraphStyle: style,
    ])
    let ranges = Self.rangesOfLooseFallback(in: text, font: font)
    if !ranges.isEmpty {
      let system = UIFont.systemFont(ofSize: font.pointSize, weight: Self.weight(of: font))
      for range in ranges { attributed.addAttribute(.font, value: system, range: range) }
    }
    self.attributed = attributed
  }

  /// The text's size when it wraps at `width`.
  func size(width: CGFloat) -> CGSize {
    let rect = attributed.boundingRect(
      with: CGSize(width: width, height: .greatestFiniteMagnitude),
      options: [.usesLineFragmentOrigin, .usesFontLeading],
      context: nil)
    return CGSize(width: ceil(rect.width), height: ceil(max(rect.height, lineHeight)))
  }

  func lineCount(width: CGFloat) -> Int {
    max(1, Int((size(width: width).height / lineHeight).rounded()))
  }

  /// The narrowest width, up to `width`, that keeps the text on as few lines as `width` does: the
  /// lines come out near one length, with no word left alone on the last.
  func balancedWidth(upTo width: CGFloat) -> CGFloat {
    let lines = lineCount(width: width)
    guard lines > 1 else { return min(width, size(width: width).width) }
    var low = width / CGFloat(lines)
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
    label.attributedText = attributed
    label.numberOfLines = 0
    label.lineBreakMode = .byWordWrapping
    label.preferredMaxLayoutWidth = width + 1
    label.horizontalAlignmentMode = .center
    label.verticalAlignmentMode = .center
    return label
  }

  // MARK: - Private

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
