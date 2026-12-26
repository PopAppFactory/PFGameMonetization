// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import PFGameMonetizationSpriteKitRIBs
import SpriteKit
import UIKit

/// The gate's card, on the package's popover host: a question, the four digits so far, and a
/// keypad of ten digits and Delete. A UI test finds its title as `playground.gate`.
final class GateNode: PremiumPopoverHost, GatePresentable {

  weak var handler: GatePresentableListener?

  init(skin: PremiumSkin, textures: PlaygroundTextures) {
    self.textures = textures
    super.init(skin: skin, isRightToLeft: false)
    name = "playground.gate"
    followScene()
  }

  func showEntry(_ digits: [Int]) {
    self.digits = digits
    entry?.text = Self.entryText(digits)
    entry?.accessibilityValue = digits.map(String.init).joined()
  }

  override func closeTapped() {
    handler?.closeTapped()
  }

  /// The question and the digits so far, then the keys from 1 to 0 and Delete.
  override var readingOrder: [SKNode] { texts + keys }

  override func layoutCard(_ layout: PremiumCardLayout) -> CGSize {
    content.removeFromParent()
    content = SKNode()
    content.zPosition = 1
    card.addChild(content)

    let ink = skin.color(for: .title)
    let title = playgroundLabel("playground.gate", size: layout.titleSize * 0.8, weight: .bold)
    title.text = "Ask a grown-up"
    title.fontColor = ink
    title.accessibilityTraits = .header
    let text = playgroundLabel("playground.gate.text", size: layout.textSize)
    text.text = "Enter your year of birth"
    text.fontColor = ink
    let entry = playgroundLabel("playground.gate.entry", size: layout.titleSize, weight: .bold)
    entry.fontColor = ink
    entry.text = Self.entryText(digits)
    self.entry = entry
    texts = [title, text, entry]

    let key = max(PremiumCardLayout.minimumTarget, min(64, (layout.cardWidth - layout.padding * 2 - 5 * 10) / 6))
    let gap: CGFloat = 10
    let rows: [[Int?]] = [[1, 2, 3, 4, 5], [6, 7, 8, 9, 0, nil]]
    let lineHeight = key + gap
    let height = layout.padding * 2 + layout.titleLineHeight + layout.textLineHeight + layout.titleLineHeight
      + gap * 3 + lineHeight * CGFloat(rows.count)

    var y = height / 2 - layout.padding - layout.titleLineHeight / 2
    title.position = CGPoint(x: 0, y: y)
    y -= layout.titleLineHeight / 2 + gap + layout.textLineHeight / 2
    text.position = CGPoint(x: 0, y: y)
    y -= layout.textLineHeight / 2 + gap + layout.titleLineHeight / 2
    entry.position = CGPoint(x: 0, y: y)
    y -= layout.titleLineHeight / 2 + gap + key / 2
    for node in [title, text, entry] {
      content.addChild(node)
    }
    keys = []
    for row in rows {
      let firstX = -(key + gap) * CGFloat(row.count - 1) / 2
      for (index, digit) in row.enumerated() {
        let name = digit.map { "playground.gate.key.\($0)" } ?? "playground.gate.key.delete"
        let button = PlaygroundButton.make(
          name, title: digit.map(String.init) ?? "⌫", size: CGSize(width: key, height: key), textures: textures,
          texture: "key", fontSize: key * 0.45, color: ink) { [weak self] in
            if let digit { self?.handler?.digitTapped(digit) } else { self?.handler?.deleteTapped() }
          }
        button.position = CGPoint(x: firstX + (key + gap) * CGFloat(index), y: y)
        button.zPosition = 2
        button.accessibilityLabel = digit.map(String.init) ?? "Delete"
        content.addChild(button)
        keys.append(button)
      }
      y -= lineHeight
    }
    return CGSize(width: min(layout.cardWidth, (key + gap) * 6 + layout.padding * 2 + layout.closeSide * 2), height: height)
  }

  // MARK: - Private

  private let textures: PlaygroundTextures
  private var content = SKNode()
  private var entry: SKLabelNode?
  private var texts: [SKNode] = []
  private var keys: [SKNode] = []
  private var digits: [Int] = []

  private static func entryText(_ digits: [Int]) -> String {
    (digits.map(String.init) + Array(repeating: "_", count: max(0, 4 - digits.count))).joined(separator: " ")
  }
}
