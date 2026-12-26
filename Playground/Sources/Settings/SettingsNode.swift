// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import PFGameMonetizationSpriteKitRIBs
import SpriteKit
import UIKit

/// Settings' card, on the package's popover host.
final class SettingsNode: PremiumPopoverHost, SettingsPresentable {

  weak var handler: SettingsPresentableListener?

  init(skin: PremiumSkin, textures: PlaygroundTextures) {
    self.textures = textures
    super.init(skin: skin, isRightToLeft: false)
    name = "playground.settings"
    followScene()
  }

  func show(_ state: SettingsState) {
    self.state = state
    relayout()
  }

  override func closeTapped() {
    handler?.closeTapped()
  }

  override func layoutCard(_ layout: PremiumCardLayout) -> CGSize {
    content.removeFromParent()
    content = SKNode()
    content.zPosition = 1
    card.addChild(content)
    let ink = skin.color(for: .title)
    let rowHeight = max(PremiumCardLayout.minimumTarget, layout.buttonHeight * 0.8)
    let gap = layout.buttonGap
    let width = min(layout.buttonsWidth, 520)

    var rows: [SKNode] = []
    let title = playgroundLabel("playground.settings", size: layout.titleSize * 0.8, weight: .bold)
    title.text = "Settings"
    title.fontColor = ink
    title.accessibilityTraits = .header
    rows.append(title)

    if state?.showsManageSubscription == true {
      rows.append(button("playground.settings.manage", PremiumTexts(provider: EnglishTexts()).text(.manageSubscription),
                         width: width, height: rowHeight, texture: "button", color: .white) { [weak self] in
        self?.handler?.manageSubscriptionTapped()
      })
    }
    let plain = state?.usesPlainSkin == true
    rows.append(button("playground.settings.skin", "Cards: " + (plain ? "plain" : "playground"),
                       width: width, height: rowHeight, texture: "key", color: ink) { [weak self] in
      self?.handler?.skinTapped()
    })

    let languages = SKNode()
    let all = PlaygroundSettings.Language.allCases
    let languageWidth = (width - gap * CGFloat(all.count - 1)) / CGFloat(all.count)
    for (index, language) in all.enumerated() {
      let selected = state?.language == language
      let node = button("playground.settings.language.\(language.rawValue)", Self.title(language),
                        width: languageWidth, height: rowHeight, texture: selected ? "button" : "key",
                        color: selected ? .white : ink) { [weak self] in
        self?.handler?.languageTapped(language)
      }
      node.accessibilityValue = selected ? "selected" : nil
      node.position = CGPoint(x: -width / 2 + languageWidth / 2 + (languageWidth + gap) * CGFloat(index), y: 0)
      languages.addChild(node)
    }
    rows.append(languages)

    let titleHeight = layout.titleLineHeight
    let height = layout.padding * 2 + titleHeight + (rowHeight + gap) * CGFloat(rows.count - 1)
    var y = height / 2 - layout.padding - titleHeight / 2
    for (index, row) in rows.enumerated() {
      row.position.y = y
      content.addChild(row)
      y -= (index == 0 ? titleHeight / 2 : rowHeight / 2) + gap + rowHeight / 2
    }
    return CGSize(width: width + layout.padding * 2 + layout.closeSide, height: height)
  }

  // MARK: - Private

  private let textures: PlaygroundTextures
  private var content = SKNode()
  private var state: SettingsState?

  private func button(
    _ name: String, _ title: String, width: CGFloat, height: CGFloat, texture: String, color: UIColor,
    action: @escaping () -> Void
  ) -> Button {
    let button = PlaygroundButton.make(
      name, title: title, size: CGSize(width: width, height: height), textures: textures, texture: texture,
      fontSize: min(22, height * 0.42), color: color, action: action)
    button.zPosition = 2
    return button
  }

  private static func title(_ language: PlaygroundSettings.Language) -> String {
    switch language {
    case .device: "Device"
    case .en: "English"
    case .de: "Deutsch"
    case .ar: "العربية"
    }
  }
}

/// Settings is in English; the package's Manage subscription text comes in English too.
private final class EnglishTexts: PremiumTextProviding {
  var language: String { "en" }
  func text(_ text: PremiumAppText) -> String { "" }
}
