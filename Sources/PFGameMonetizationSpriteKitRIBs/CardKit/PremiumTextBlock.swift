// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import SpriteKit
import UIKit

/// A centred block of text: measured with UIKit, drawn by an `SKLabelNode` at the same width, so
/// the card is laid out from sizes it can test without a screen.
struct PremiumTextBlock {
  let text: String
  let font: UIFont
  let color: UIColor
  let lineHeight: CGFloat
  let isRightToLeft: Bool

  /// The text as the label draws it.
  var attributed: NSAttributedString {
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    style.minimumLineHeight = lineHeight
    style.maximumLineHeight = lineHeight
    style.baseWritingDirection = isRightToLeft ? .rightToLeft : .leftToRight
    style.lineBreakMode = .byWordWrapping
    return NSAttributedString(string: text, attributes: [
      .font: font,
      .foregroundColor: color,
      .paragraphStyle: style,
    ])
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
  func label(width: CGFloat) -> SKLabelNode {
    let label = SKLabelNode()
    label.attributedText = attributed
    label.numberOfLines = 0
    label.lineBreakMode = .byWordWrapping
    label.preferredMaxLayoutWidth = width + 1
    label.horizontalAlignmentMode = .center
    label.verticalAlignmentMode = .center
    return label
  }
}
