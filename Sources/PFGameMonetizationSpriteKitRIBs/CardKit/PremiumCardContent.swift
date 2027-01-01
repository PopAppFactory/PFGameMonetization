// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import SpriteKit

/// What the kit's own cards, the premium cards and the swipe gate, are made of: pieces one under the
/// other, and texts in the skin's type.
extension PremiumPopoverHost {

  /// One of a card's pieces: centred on its origin, `height` tall, with a gap under it unless it is
  /// the last. On a card taller than its pieces need, the gaps that grow share what is free.
  struct Piece {
    let node: SKNode
    let height: CGFloat
    let gap: CGFloat
    let gapGrows: Bool

    init(node: SKNode, height: CGFloat, gap: CGFloat = 0, gapGrows: Bool = false) {
      self.node = node
      self.height = height
      self.gap = gap
      self.gapGrows = gapGrows
    }
  }

  /// Stands `pieces` one under the other on `content`, centred on its origin, and returns the size of
  /// the card that holds them: as tall as they need, or as tall as the layout has every card. Where no
  /// gap grows, the pieces stand together in the middle. `bottom` is the room under the last piece.
  func stack(_ pieces: [Piece], on content: SKNode, layout: PremiumCardLayout, bottom: CGFloat? = nil) -> CGSize {
    let gaps = pieces.dropLast()
    let needed = pieces.reduce(0) { $0 + $1.height } + gaps.reduce(0) { $0 + $1.gap }
      + layout.padding + (bottom ?? layout.padding)
    let height = max(needed.rounded(.up), layout.fixedHeight ?? 0)
    let free = layout.fixedHeight == nil ? 0 : height - needed
    let growing = gaps.filter(\.gapGrows).count
    var top = height / 2 - layout.padding - (growing == 0 ? free / 2 : 0)
    for piece in pieces {
      piece.node.position = CGPoint(x: 0, y: top - piece.height / 2)
      content.addChild(piece.node)
      top -= piece.height + piece.gap + (piece.gapGrows ? free / CGFloat(max(1, growing)) : 0)
    }
    return CGSize(width: layout.cardWidth, height: height)
  }

  /// The art over the title, from what `draw` gives for a height: lower where it would run under the
  /// close icon, so that it clears the icon on both sides.
  func art(_ layout: PremiumCardLayout, height: CGFloat, draw: (CGFloat) -> SKNode?) -> Piece? {
    guard let art = draw(height) else { return nil }
    let room = layout.cardWidth - (layout.closeInset + layout.closeSide) * 2
    let size = art.calculateAccumulatedFrame().size
    guard size.width > room, room > 0 else { return Piece(node: art, height: height, gap: layout.artToTitle) }
    let lower = (height * room / size.width).rounded(.down)
    return draw(lower).map { Piece(node: $0, height: lower, gap: layout.artToTitle) }
  }

  /// The card's title, in lines near one length: clear of the close icon beside it, or as wide as the
  /// paragraph under art that stands beside the icon.
  func title(_ text: String, identifier: String, isUnderArt: Bool, layout: PremiumCardLayout) -> (label: PremiumSpokenLabel, piece: Piece) {
    let (label, height) = label(
      text, role: .title, size: layout.titleSize, lineHeight: layout.titleLineHeight,
      upTo: isUnderArt && layout.isTitleUnderArtWide ? layout.textWidth : layout.titleWidth)
    label.name = "premium.title"
    label.readAloud(as: [.header, .staticText], identifier: identifier)
    return (label, Piece(node: label, height: height, gap: layout.titleToText))
  }

  /// The card's title in the lines a skin letters: each stays whole, and one that is wider than `width`
  /// gets smaller. VoiceOver reads `text`.
  func title(
    _ lines: [PremiumTitleLine], reading text: String, identifier: String, upTo width: CGFloat, layout: PremiumCardLayout
  ) -> (label: PremiumSpokenLabel, piece: Piece) {
    let blocks = lines.map { line in
      var factor: CGFloat = 1
      while true {
        let block = PremiumTextBlock(
          text: line.text, font: line.font.withSize(line.font.pointSize * factor), color: line.color,
          lineHeight: line.lineHeight * factor, isRightToLeft: isRightToLeft, style: line.style)
        let length = block.size(width: .greatestFiniteMagnitude).width
        guard length > width, factor > 0.1 else { return block }
        // More than one step where a font sets smaller type wider, for its size, as the system font does.
        factor *= min(0.99, width / length)
      }
    }
    let title = NSMutableAttributedString()
    for (index, block) in blocks.enumerated() {
      let line = NSMutableAttributedString(attributedString: block.attributed)
      if index < blocks.count - 1 { line.mutableString.append("\n") }
      title.append(line)
    }
    let label = PremiumSpokenLabel()
    label.spoken = text
    label.attributedText = title
    label.numberOfLines = 0
    label.lineBreakMode = .byWordWrapping
    // Wider than any of the lines, so that none wraps.
    label.preferredMaxLayoutWidth = layout.cardWidth
    label.horizontalAlignmentMode = .center
    label.verticalAlignmentMode = .center
    label.name = "premium.title"
    label.readAloud(as: [.header, .staticText], identifier: identifier)
    return (label, Piece(node: label, height: blocks.reduce(0) { $0 + $1.lineHeight }.rounded(.up), gap: layout.titleToText))
  }

  /// The card's paragraph, in lines near one length.
  func paragraph(_ text: String, identifier: String, gap: CGFloat, layout: PremiumCardLayout) -> (label: PremiumSpokenLabel, piece: Piece) {
    let (label, height) = label(
      text, role: .text, size: layout.textSize, lineHeight: layout.textLineHeight, upTo: layout.textWidth)
    label.name = identifier
    label.readAloud(as: .staticText, identifier: identifier)
    return (label, Piece(node: label, height: height, gap: gap))
  }

  /// A text in the skin's type for `role`.
  func block(_ text: String, role: PremiumTextRole, size: CGFloat, lineHeight: CGFloat) -> PremiumTextBlock {
    PremiumTextBlock(
      text: text,
      font: skin.font(for: role, size: size),
      color: skin.color(for: role),
      lineHeight: lineHeight,
      isRightToLeft: isRightToLeft,
      style: skin.style(for: role))
  }

  // MARK: - Private

  private func label(
    _ text: String, role: PremiumTextRole, size: CGFloat, lineHeight: CGFloat, upTo width: CGFloat
  ) -> (PremiumSpokenLabel, height: CGFloat) {
    let block = block(text, role: role, size: size, lineHeight: lineHeight)
    let width = block.balancedWidth(upTo: width)
    return (block.label(width: width), block.size(width: width).height)
  }
}
