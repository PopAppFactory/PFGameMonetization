// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import SpriteKit
import UIKit

/// One premium card, drawn with the app's skin: its art, its balanced title, its paragraph, its
/// buttons with their terms under them, and its links, mirrored in a right-to-left language.
///
/// VoiceOver reads the title, a heading, then the paragraph, each button with its terms, the links
/// and the close icon. A UI test finds the title by the card's identifier, `premium.card.start` and
/// so on, the paragraph by `premium.text`, and each control by its action's identifier; a button's
/// value is its terms.
public final class PremiumCardNode: PremiumPopoverHost {

  /// What the card says.
  public private(set) var content: PremiumCard
  /// A touch on a button, a link or the close icon, or outside the card.
  public var onAction: ((PremiumCardAction) -> Void)?
  public private(set) var isBusy = false
  /// The card's buttons and links, by what they send; the close icon is `closeButton`.
  public private(set) var controls: [PremiumCardAction: Button] = [:]
  /// The lines of terms, by the action of the button they stand under.
  public private(set) var termsLabels: [PremiumCardAction: SKLabelNode] = [:]
  /// The buttons' titles, by the action of the button they stand on.
  public private(set) var buttonTitleLabels: [PremiumCardAction: SKLabelNode] = [:]
  public private(set) var titleLabel: SKLabelNode?
  public private(set) var textLabel: SKLabelNode?
  public private(set) var artNode: SKNode?

  /// The alpha of the controls while the card is busy.
  public static let busyAlpha: CGFloat = 0.6

  public init(card: PremiumCard, skin: PremiumSkin, isRightToLeft: Bool) {
    content = card
    super.init(skin: skin, isRightToLeft: isRightToLeft)
    apply(card)
  }

  /// Takes new texts in place, and keeps the busy state.
  public func update(_ card: PremiumCard) {
    content = card
    apply(card)
    relayout()
  }

  /// Dims and disables the controls while a purchase or a restore runs, or brings them back.
  public func setBusy(_ busy: Bool) {
    isBusy = busy
    isInteractionPaused = busy
    applyBusy()
  }

  /// Runs the action a control sends; the tests call it for a touch.
  public func send(_ action: PremiumCardAction) {
    guard !isBusy else { return }
    onAction?(action)
  }

  public override func closeTapped() {
    send(.close)
  }

  // MARK: - Layout

  public override func layoutCard(_ layout: PremiumCardLayout) -> CGSize {
    contentNode.removeFromParent()
    contentNode = SKNode()
    contentNode.zPosition = 1
    card.addChild(contentNode)
    controls = [:]
    termsLabels = [:]
    buttonTitleLabels = [:]

    let art = art(layout, height: layout.artHeight) { skin.art(for: content, height: $0) }
    artNode = art?.node
    let title = cardTitle(isUnderArt: art != nil, layout: layout)
    titleLabel = title.label
    let links = content.links.isEmpty ? nil : linkGroup(layout)
    let textToButtons = (links == nil ? layout.textToButtonWithoutLinks : nil) ?? layout.textToButtons
    let text = paragraph(content.text, identifier: PremiumIdentifier.text, gap: textToButtons, layout: layout)
    textLabel = text.label
    let buttons = buttonGroup(layout)

    // With links, the free room of a card of a fixed height goes above and below the buttons.
    let pieces = [
      art, title.piece,
      Piece(node: text.label, height: text.piece.height, gap: text.piece.gap, gapGrows: links != nil),
      Piece(node: buttons.node, height: buttons.height, gap: layout.buttonsToLinks, gapGrows: links != nil),
      links.map { Piece(node: $0.node, height: $0.height) },
    ]
    let size = stack(
      pieces.compactMap { $0 }, on: contentNode, layout: layout, bottom: links == nil ? nil : layout.paddingUnderLinks)
    applyBusy()
    return size
  }

  public override var readingOrder: [SKNode] {
    let actions = content.buttons.map(\.action) + content.links.map(\.action)
    return [titleLabel, textLabel].compactMap { $0 } + actions.compactMap { controls[$0] }
  }

  // MARK: - Private

  private var contentNode = SKNode()

  /// The title in the skin's own lines, or else in the kit's. VoiceOver reads a line end as a space.
  private func cardTitle(isUnderArt: Bool, layout: PremiumCardLayout) -> (label: PremiumSpokenLabel, piece: Piece) {
    let lines = skin.titleLines(of: content, layout: layout)
    guard !lines.isEmpty else {
      return title(content.title, identifier: content.kind.identifier, isUnderArt: isUnderArt, layout: layout)
    }
    return title(
      lines, reading: content.title.replacingOccurrences(of: "\n", with: " "), identifier: content.kind.identifier,
      upTo: isUnderArt && layout.isTitleUnderArtWide ? layout.textWidth : layout.titleWidth, layout: layout)
  }

  private func apply(_ card: PremiumCard) {
    name = card.kind.identifier
    isClosable = card.closable
    closeLabel = card.closeLabel
  }

  private func applyBusy() {
    for button in controls.values {
      button.isEnabled = !isBusy
      button.alpha = isBusy ? Self.busyAlpha : 1
    }
  }

  /// The buttons, each with its terms under it, centred on the group's origin.
  private func buttonGroup(_ layout: PremiumCardLayout) -> (node: SKNode, height: CGFloat) {
    let group = SKNode()
    let items = content.buttons
    guard !items.isEmpty else { return (group, 0) }
    let inRow = !layout.isNarrow
      && (content.arrangement == .row || (content.arrangement == .column && layout.columnStandsInARow))

    if content.arrangement == .single || items.count == 1 {
      let item = items[0]
      let titleWidth = block(item.title, role: .button, size: layout.buttonTitleSize, lineHeight: layout.buttonTitleSize)
        .size(width: .greatestFiniteMagnitude).width
      let width = layout.isSingleButtonWide
        ? layout.buttonsWidth
        : min(layout.buttonsWidth, max(layout.buttonsWidth * 0.45, titleWidth + layout.buttonSidePadding * 2))
      let column = buttonColumn(item, width: width, titleSize: titleSize(of: items, width: width, layout: layout), layout: layout)
      column.node.position = CGPoint(x: 0, y: 0)
      group.addChild(column.node)
      return (group, column.height)
    }

    if inRow {
      let width = ((layout.buttonsWidth - layout.buttonGap * CGFloat(items.count - 1)) / CGFloat(items.count)).rounded(.down)
      let titleSize = titleSize(of: items, width: width, layout: layout)
      let columns = items.map { buttonColumn($0, width: width, titleSize: titleSize, layout: layout) }
      let height = columns.map(\.height).max() ?? 0
      let step = width + layout.buttonGap
      let firstX = -step * CGFloat(items.count - 1) / 2
      for (index, column) in columns.enumerated() {
        let x = firstX + step * CGFloat(index)
        // Each column's top on the group's top.
        column.node.position = CGPoint(x: isRightToLeft ? -x : x, y: height / 2 - column.height / 2)
        group.addChild(column.node)
      }
      return (group, height)
    }

    let titleSize = titleSize(of: items, width: layout.buttonsWidth, layout: layout)
    let columns = items.map { buttonColumn($0, width: layout.buttonsWidth, titleSize: titleSize, layout: layout) }
    let height = columns.reduce(0) { $0 + $1.height } + layout.buttonGap * CGFloat(columns.count - 1)
    var top = height / 2
    for column in columns {
      column.node.position = CGPoint(x: 0, y: top - column.height / 2)
      group.addChild(column.node)
      top -= column.height + layout.buttonGap
    }
    return (group, height)
  }

  /// The one size the titles of a card's buttons are set in: the layout's, or the smaller one the
  /// longest title needs to stay on its button of `width`.
  private func titleSize(of items: [PremiumCard.Button], width: CGFloat, layout: PremiumCardLayout) -> CGFloat {
    let size = layout.buttonTitleSize
    let room = width - layout.buttonSidePadding * 2
    let longest = items
      .map { block($0.title, role: .button, size: size, lineHeight: size).size(width: .greatestFiniteMagnitude).width }
      .max() ?? 0
    guard longest > room else { return size }
    return max(10, (size * room / longest).rounded(.down))
  }

  /// A button with its terms under it, centred on the column's origin. The terms are part of the
  /// button: a finger on them presses it, and VoiceOver reads them after its title.
  private func buttonColumn(
    _ item: PremiumCard.Button, width: CGFloat, titleSize: CGFloat, layout: PremiumCardLayout
  ) -> (node: SKNode, height: CGFloat) {
    let column = SKNode()
    let size = CGSize(width: width, height: layout.buttonHeight)
    let button = Button(
      texture: skin.buttonTexture(size: size, cornerRadius: layout.buttonCornerRadius, pressed: false),
      size: size)
    button.setTexture(
      skin.buttonTexture(size: size, cornerRadius: layout.buttonCornerRadius, pressed: true),
      forState: .highlighted)
    configure(button, action: item.action, label: item.title)

    let label = block(item.title, role: .button, size: titleSize, lineHeight: titleSize)
      .label(width: width - layout.buttonSidePadding * 2)
    label.numberOfLines = 1
    label.zPosition = 1
    button.addChild(label)
    buttonTitleLabels[item.action] = label

    var height = layout.buttonHeight
    if let terms = item.terms, !terms.isEmpty {
      let block = block(terms, role: .terms, size: layout.termsSize, lineHeight: layout.termsLineHeight)
      let termsWidth = block.balancedWidth(upTo: width)
      let termsHeight = block.size(width: termsWidth).height
      height += layout.termsGap + termsHeight
      let node = block.label(width: termsWidth)
      node.name = item.action.identifier + ".terms"
      node.position = CGPoint(x: 0, y: layout.buttonHeight / 2 - height + termsHeight / 2)
      button.addChild(node)
      termsLabels[item.action] = node
      button.accessibilityValue = terms
      button.touchBounds = CGRect(x: -width / 2, y: layout.buttonHeight / 2 - height, width: width, height: height)
    }

    button.position = CGPoint(x: 0, y: height / 2 - layout.buttonHeight / 2)
    column.addChild(button)
    return (column, height)
  }

  private func linkGroup(_ layout: PremiumCardLayout) -> (node: SKNode, height: CGFloat) {
    guard layout.isNarrow else { return dottedLinkGroup(layout, upTo: layout.textWidth) }
    return oneLinkLine(layout) ?? narrowLinkGroup(layout)
  }

  /// The links of a narrow card whose layout keeps them on one line, in type that makes the line no
  /// wider than the buttons. Nil where the smallest type still runs off the card.
  private func oneLinkLine(_ layout: PremiumCardLayout) -> (node: SKNode, height: CGFloat)? {
    guard layout.linksStayOnOneLine else { return nil }
    var line = layout
    func length() -> CGFloat {
      let dots = Array(repeating: ("·", PremiumTextRole.terms), count: content.links.count - 1)
      return (content.links.map { ($0.title, .link) } + dots).reduce(line.linkGap * 2 * CGFloat(dots.count)) {
        $0 + block($1.0, role: $1.1, size: line.termsSize, lineHeight: line.termsLineHeight)
          .size(width: .greatestFiniteMagnitude).width
      }
    }
    line.termsSize *= min(1, layout.buttonsWidth / length())
    // The system font sets smaller type wider, for its size.
    while length() > layout.buttonsWidth { line.termsSize -= 0.1 }
    line.termsSize = max(PremiumCardLayout.smallestLink, line.termsSize)
    let room = layout.cardWidth - Self.linkMargin * 2
    return length() <= room ? dottedLinkGroup(line, upTo: room) : nil
  }

  /// The links in lines no longer than `width`, a dot between two, centred on the group's origin.
  private func dottedLinkGroup(_ layout: PremiumCardLayout, upTo width: CGFloat) -> (node: SKNode, height: CGFloat) {
    let group = SKNode()
    let blocks = content.links.map {
      (link: $0, block: block($0.title, role: .link, size: layout.termsSize, lineHeight: layout.termsLineHeight))
    }
    let dot = block("·", role: .terms, size: layout.termsSize, lineHeight: layout.termsLineHeight)
    let dotWidth = dot.size(width: .greatestFiniteMagnitude).width
    let spacer = layout.linkGap * 2 + dotWidth

    var lines: [[(link: PremiumCard.Link, block: PremiumTextBlock, width: CGFloat)]] = [[]]
    var lineWidth: CGFloat = 0
    for item in blocks {
      let linkWidth = min(width, item.block.size(width: width).width)
      let extra = lines[lines.count - 1].isEmpty ? linkWidth : spacer + linkWidth
      if lineWidth + extra > width, !lines[lines.count - 1].isEmpty {
        lines.append([])
        lineWidth = linkWidth
      } else {
        lineWidth += extra
      }
      lines[lines.count - 1].append((item.link, item.block, linkWidth))
    }

    let lineHeight = layout.linkLineHeight
    let height = lineHeight * CGFloat(lines.count)
    for (row, line) in lines.enumerated() {
      let total = line.reduce(0) { $0 + $1.width } + spacer * CGFloat(line.count - 1)
      var x = -total / 2
      let y = height / 2 - lineHeight * (CGFloat(row) + 0.5)
      for (index, item) in line.enumerated() {
        if index > 0 {
          let dotLabel = dot.label(width: dotWidth)
          let dotX = x + spacer / 2
          dotLabel.position = CGPoint(x: isRightToLeft ? -dotX : dotX, y: y)
          group.addChild(dotLabel)
          x += spacer
        }
        // A finger finds a link from the dot before it to the dot after it.
        let target = CGSize(width: max(item.width + spacer, PremiumCardLayout.minimumTarget), height: lineHeight)
        let button = Button(texture: nil, size: target)
        configure(button, action: item.link.action, label: item.link.title)
        let label = item.block.label(width: item.width)
        label.zPosition = 1
        button.addChild(label)
        let centreX = x + item.width / 2
        button.position = CGPoint(x: isRightToLeft ? -centreX : centreX, y: y)
        group.addChild(button)
        x += item.width
      }
    }
    return (group, height)
  }

  /// The links of a narrow card, without dots, each on at most two lines of its column. The three share
  /// one line, or the first takes a line of its own where their longest words have no room side by side.
  private func narrowLinkGroup(_ layout: PremiumCardLayout) -> (node: SKNode, height: CGFloat) {
    let links = content.links.map {
      LinkColumn(
        link: $0, block: block($0.title, role: .link, size: layout.termsSize, lineHeight: layout.termsLineHeight),
        width: layout.textWidth)
    }
    let rows = [[links], [Array(links.prefix(1)), Array(links.dropFirst())]].lazy.compactMap { rows in
      let spread = rows.compactMap { Self.spread($0, over: layout.textWidth) }
      return spread.count == rows.count ? spread : nil
    }.first ?? links.map { [$0] }

    let group = SKNode()
    let heights = rows.map { row in
      max(layout.linkLineHeight, row.map { $0.block.size(width: $0.width).height }.max() ?? 0)
    }
    let height = heights.reduce(0, +)
    var top = height / 2
    for (row, rowHeight) in zip(rows, heights) {
      var left = -row.reduce(Self.narrowLinkGap * CGFloat(row.count - 1)) { $0 + $1.width } / 2
      for column in row {
        let button = Button(texture: nil, size: CGSize(width: column.width, height: rowHeight))
        configure(button, action: column.link.action, label: column.link.title)
        let label = column.block.label(width: column.block.balancedWidth(upTo: column.width))
        label.zPosition = 1
        button.addChild(label)
        let x = left + column.width / 2
        button.position = CGPoint(x: isRightToLeft ? -x : x, y: top - rowHeight / 2)
        group.addChild(button)
        left += column.width + Self.narrowLinkGap
      }
      top -= rowHeight
    }
    return (group, height)
  }

  /// A link of a narrow card, in its column.
  private struct LinkColumn {
    let link: PremiumCard.Link
    let block: PremiumTextBlock
    var width: CGFloat
  }

  /// One line of links in columns of one width, as long as each holds its longest word. A link with a
  /// longer one, such as "конфиденциальности", gets a column as wide as that word, and the others share
  /// the rest. Nil where the longest words have no room side by side, or a link needs a third line.
  private static func spread(_ links: [LinkColumn], over width: CGFloat) -> [LinkColumn]? {
    var links = links
    let words = links.map { $0.block.longestPart.rounded(.up) }
    var room = width - narrowLinkGap * CGFloat(links.count - 1)
    var equal = Array(links.indices)
    while !equal.isEmpty {
      let part = (room / CGFloat(equal.count)).rounded(.down)
      let wider = equal.filter { words[$0] > part }
      guard !wider.isEmpty else {
        equal.forEach { links[$0].width = part }
        return links.allSatisfy { $0.block.fits(width: $0.width, lines: 2) } ? links : nil
      }
      for index in wider {
        links[index].width = words[index]
        room -= words[index]
      }
      equal.removeAll(where: wider.contains)
    }
    return nil
  }

  /// Between two links of a narrow card.
  private static let narrowLinkGap: CGFloat = 8
  /// Between one line of links and the card's edge.
  private static let linkMargin: CGFloat = 8

  private func configure(_ button: Button, action: PremiumCardAction, label: String) {
    button.name = action.identifier
    button.accessibilityIdentifier = action.identifier
    button.accessibilityLabel = label
    button.zPosition = 2
    button.action = { [weak self] in self?.send(action) }
    controls[action] = button
  }
}
