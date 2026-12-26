// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import SpriteKit
import UIKit

public extension PremiumCardAction {
  /// The name, and the accessibility identifier, of the control that sends the action.
  var identifier: String {
    switch self {
    case .close: "premium.button.close"
    case .choose(.monthly): "premium.button.monthly"
    case .choose(.lifetime): "premium.button.lifetime"
    case .getPremium: "premium.button.getPremium"
    case .buy(.monthly): "premium.button.buyMonthly"
    case .buy(.lifetime): "premium.button.buyLifetime"
    case .ok: "premium.button.ok"
    case .privacy: "premium.link.privacy"
    case .terms: "premium.link.terms"
    case .restore: "premium.link.restore"
    }
  }
}

public extension PremiumCard.Kind {
  /// The card node's name, and its title's accessibility identifier.
  var identifier: String { "premium.card.\(rawValue)" }
}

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

  /// The paragraph's name, and its accessibility identifier.
  public static let textIdentifier = "premium.text"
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

    var pieces: [(node: SKNode, height: CGFloat, gapAfter: CGFloat)] = []
    artNode = nil
    if content.showsArt, let art = skin.art(height: layout.artHeight) {
      artNode = art
      pieces.append((art, layout.artHeight, layout.artToTitle))
    }

    let title = block(content.title, role: .title, size: layout.titleSize, lineHeight: layout.titleLineHeight)
    let titleWidth = title.balancedWidth(upTo: layout.titleWidth)
    let titleLabel = title.label(width: titleWidth)
    titleLabel.name = "premium.title"
    titleLabel.readAloud(as: [.header, .staticText], identifier: content.kind.identifier)
    self.titleLabel = titleLabel
    pieces.append((titleLabel, title.size(width: titleWidth).height, layout.titleToText))

    let text = block(content.text, role: .text, size: layout.textSize, lineHeight: layout.textLineHeight)
    let textWidth = text.balancedWidth(upTo: layout.textWidth)
    let textLabel = text.label(width: textWidth)
    textLabel.name = Self.textIdentifier
    textLabel.readAloud(as: .staticText, identifier: Self.textIdentifier)
    self.textLabel = textLabel
    pieces.append((textLabel, text.size(width: textWidth).height, layout.textToButtons))

    let buttons = buttonGroup(layout)
    pieces.append((buttons.node, buttons.height, content.links.isEmpty ? 0 : layout.buttonsToLinks))

    if !content.links.isEmpty {
      let links = linkGroup(layout)
      pieces.append((links.node, links.height, 0))
    }

    let contentHeight = pieces.reduce(0) { $0 + $1.height + $1.gapAfter }
    let height = (contentHeight + layout.padding * 2).rounded(.up)
    var top = height / 2 - layout.padding
    for piece in pieces {
      piece.node.position = CGPoint(x: 0, y: top - piece.height / 2)
      contentNode.addChild(piece.node)
      top -= piece.height + piece.gapAfter
    }
    applyBusy()
    return CGSize(width: layout.cardWidth, height: height)
  }

  public override var readingOrder: [SKNode] {
    let actions = content.buttons.map(\.action) + content.links.map(\.action)
    return [titleLabel, textLabel].compactMap { $0 } + actions.compactMap { controls[$0] }
  }

  // MARK: - Private

  private var contentNode = SKNode()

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

  private func block(_ text: String, role: PremiumTextRole, size: CGFloat, lineHeight: CGFloat) -> PremiumTextBlock {
    PremiumTextBlock(
      text: text,
      font: skin.font(for: role, size: size),
      color: skin.color(for: role),
      lineHeight: lineHeight,
      isRightToLeft: isRightToLeft)
  }

  /// The buttons, each with its terms under it, centred on the group's origin.
  private func buttonGroup(_ layout: PremiumCardLayout) -> (node: SKNode, height: CGFloat) {
    let group = SKNode()
    let items = content.buttons
    guard !items.isEmpty else { return (group, 0) }
    let inRow = content.arrangement == .row
      || (content.arrangement == .column && layout.columnStandsInARow)

    if content.arrangement == .single || items.count == 1 {
      let item = items[0]
      let titleWidth = block(item.title, role: .button, size: layout.buttonTitleSize, lineHeight: layout.buttonTitleSize)
        .size(width: .greatestFiniteMagnitude).width
      let width = min(layout.buttonsWidth, max(layout.buttonsWidth * 0.45, titleWidth + layout.buttonSidePadding * 2))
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
      let termsHeight = block.size(width: width).height
      height += layout.termsGap + termsHeight
      let node = block.label(width: width)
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

  /// The links in lines, a dot between two, centred on the group's origin.
  private func linkGroup(_ layout: PremiumCardLayout) -> (node: SKNode, height: CGFloat) {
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
      let width = min(layout.textWidth, item.block.size(width: layout.textWidth).width)
      let extra = lines[lines.count - 1].isEmpty ? width : spacer + width
      if lineWidth + extra > layout.textWidth, !lines[lines.count - 1].isEmpty {
        lines.append([])
        lineWidth = width
      } else {
        lineWidth += extra
      }
      lines[lines.count - 1].append((item.link, item.block, width))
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
        let target = CGSize(width: max(item.width, PremiumCardLayout.minimumTarget), height: lineHeight)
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

  private func configure(_ button: Button, action: PremiumCardAction, label: String) {
    button.name = action.identifier
    button.accessibilityIdentifier = action.identifier
    button.accessibilityLabel = label
    button.zPosition = 2
    button.action = { [weak self] in self?.send(action) }
    controls[action] = button
  }
}
