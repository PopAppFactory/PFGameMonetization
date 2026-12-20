// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import PFGameMonetizationSpriteKitRIBs
import SpriteKit
import UIKit

/// The menu: the title, the access, Play and Settings.
final class MenuScene: PlaygroundScene, MenuPresentable, MenuSceneControllable {

  weak var handler: MenuPresentableListener?

  init(textures: PlaygroundTextures, skin: @escaping () -> PremiumSkin, clock: PremiumClock) {
    self.skin = skin
    self.clock = clock
    title = playgroundLabel("playground.label.title", size: 44, weight: .bold)
    accessLabel = playgroundLabel("playground.label.access", size: 20)
    play = PlaygroundButton.make("playground.button.play", title: "Play", size: CGSize(width: 260, height: 84),
                                 textures: textures, fontSize: 34) {}
    settings = PlaygroundButton.make("playground.button.settings", title: "Settings", size: CGSize(width: 200, height: 60),
                                     textures: textures, texture: "key", fontSize: 22,
                                     color: UIColor(red: 0.23, green: 0.2, blue: 0.27, alpha: 1)) {}
    super.init()
    title.text = "Monetization Playground"
    for node in [title, accessLabel, play, settings] as [SKNode] {
      addChild(node)
    }
    play.action = { [weak self] in self?.handler?.playTapped() }
    settings.action = { [weak self] in self?.handler?.settingsTapped() }
  }

  override func layoutContent(in safeArea: CGRect) {
    let midX = safeArea.midX
    title.position = CGPoint(x: midX, y: safeArea.maxY - safeArea.height * 0.2)
    accessLabel.position = CGPoint(x: midX, y: title.position.y - 50)
    play.position = CGPoint(x: midX, y: safeArea.midY - 10)
    settings.position = CGPoint(x: midX, y: safeArea.minY + safeArea.height * 0.18)
  }

  // MARK: - MenuPresentable

  func showAccess(_ access: PremiumAccess) {
    accessLabel.text = access.playgroundText
    accessLabel.accessibilityValue = access.playgroundValue
  }

  func showWait() {
    showWait(skin: skin(), clock: clock)
  }

  // MARK: - Private

  private let skin: () -> PremiumSkin
  private let clock: PremiumClock
  private let title: SKLabelNode
  private let accessLabel: SKLabelNode
  private let play: Button
  private let settings: Button
}
