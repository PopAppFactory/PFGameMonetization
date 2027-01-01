// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import SpriteKit

/// What the kit's own cards, the premium cards and the swipe gate, are made of: pieces one under the
/// other, and texts in the skin's type.
extension PremiumPopoverHost {

  /// One of a card's pieces: centred on its origin, `height` tall, with a gap under it unless it is
  /// the last.
  struct Piece {
    let node: SKNode
    let height: CGFloat
    let gap: CGFloat

    init(node: SKNode, height: CGFloat, gap: CGFloat = 0) {
      self.node = node
      self.height = height
      self.gap = gap
    }
  }

  /// Stands `pieces` one under the other on `content`, centred on its origin, and returns the size of
  /// the card that holds them.
  func stack(_ pieces: [Piece], on content: SKNode, layout: PremiumCardLayout) -> CGSize {
    let gaps = pieces.dropLast().reduce(0) { $0 + $1.gap }
    let height = (pieces.reduce(0) { $0 + $1.height } + gaps + layout.padding * 2).rounded(.up)
    var top = height / 2 - layout.padding
    for piece in pieces {
      piece.node.position = CGPoint(x: 0, y: top - piece.height / 2)
      content.addChild(piece.node)
      top -= piece.height + piece.gap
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
