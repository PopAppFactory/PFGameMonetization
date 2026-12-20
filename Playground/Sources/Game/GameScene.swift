// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import PFGameMonetizationSpriteKitRIBs
import SpriteKit
import UIKit

/// The game: Back, the two levels, the round's tiles and what to tap next.
final class GameScene: PlaygroundScene, GamePresentable, GameSceneControllable {

  weak var handler: GamePresentableListener?

  init(textures: PlaygroundTextures, skin: @escaping () -> PremiumSkin, clock: PremiumClock) {
    self.textures = textures
    self.skin = skin
    self.clock = clock
    let ink = UIColor(red: 0.23, green: 0.2, blue: 0.27, alpha: 1)
    back = PlaygroundButton.make("playground.button.back", title: "Back", size: CGSize(width: 120, height: 52),
                                 textures: textures, texture: "key", fontSize: 20, color: ink) {}
    levels = GameLevel.allCases.map { level in
      PlaygroundButton.make("playground.button.level\(level.rawValue)", title: level.title, size: CGSize(width: 230, height: 52),
                            textures: textures, texture: "key", fontSize: 20, color: ink) {}
    }
    levelLabel = playgroundLabel("playground.label.level", size: 30, weight: .bold)
    roundLabel = playgroundLabel("playground.label.round", size: 24)
    super.init()
    for node in [back, levelLabel, roundLabel] as [SKNode] {
      addChild(node)
    }
    back.action = { [weak self] in self?.handler?.backTapped() }
    for (index, button) in levels.enumerated() {
      addChild(button)
      let level = GameLevel.allCases[index]
      button.action = { [weak self] in self?.handler?.levelTapped(level) }
    }
  }

  override func layoutContent(in safeArea: CGRect) {
    back.position = CGPoint(x: safeArea.minX + 24 + back.size.width / 2, y: safeArea.maxY - 24 - back.size.height / 2)
    for (index, button) in levels.enumerated() {
      let offset = (CGFloat(index) - 0.5) * (button.size.width + 16)
      button.position = CGPoint(x: safeArea.midX + offset, y: back.position.y)
    }
    levelLabel.position = CGPoint(x: safeArea.midX, y: back.position.y - 70)
    roundLabel.position = CGPoint(x: safeArea.midX, y: safeArea.minY + 50)
    layoutTiles(in: safeArea)
  }

  // MARK: - GamePresentable

  func show(level: GameLevel, round: GameRound, locked: Bool) {
    levelLabel.text = level.title
    if round.count != tiles.count {
      tiles.forEach { $0.removeFromParent() }
      tiles = (1...round.count).map(makeTile)
      tiles.forEach(addChild)
      layoutTiles(in: safeAreaFrame)
    }
    for (index, tile) in tiles.enumerated() {
      let number = index + 1
      let done = round.isDone(number)
      tile.setTexture(textures.texture(done ? "tile-done" : "tile"), forState: .normal)
      tile.accessibilityValue = done ? "done" : "open"
      tile.alpha = locked ? 0.45 : 1
    }
    let text: String
    if locked {
      text = "Premium: touch a tile to unlock"
    } else if round.isFinished {
      text = "Well done!"
    } else {
      text = "Tap \(round.next)"
    }
    roundLabel.text = text
    roundLabel.accessibilityValue = locked ? "locked" : round.isFinished ? "finished" : "next \(round.next)"
  }

  func showWait() {
    showWait(skin: skin(), clock: clock)
  }

  // MARK: - Private

  private let textures: PlaygroundTextures
  private let skin: () -> PremiumSkin
  private let clock: PremiumClock
  private let back: Button
  private let levels: [Button]
  private let levelLabel: SKLabelNode
  private let roundLabel: SKLabelNode
  private var tiles: [Button] = []

  /// The tiles stand in a row, in order, in the middle of the safe area.
  private func layoutTiles(in safeArea: CGRect) {
    guard !tiles.isEmpty else { return }
    let side = min(110, (safeArea.width - 80) / CGFloat(tiles.count) - 16)
    let step = side + 16
    let firstX = safeArea.midX - step * CGFloat(tiles.count - 1) / 2
    for (index, tile) in tiles.enumerated() {
      tile.size = CGSize(width: side, height: side)
      tile.setContentSize(tile.size)
      tile.position = CGPoint(x: firstX + step * CGFloat(index), y: safeArea.midY - 20)
    }
  }

  private func makeTile(_ number: Int) -> Button {
    let tile = Button(texture: textures.texture("tile"), size: CGSize(width: 96, height: 96))
    tile.name = "playground.tile.\(number)"
    tile.accessibilityIdentifier = tile.name
    tile.accessibilityLabel = "\(number)"
    let label = playgroundLabel(tile.name! + ".title", size: 40, weight: .bold)
    label.text = "\(number)"
    label.fontColor = .white
    label.zPosition = 1
    tile.addChild(label)
    tile.action = { [weak self] in self?.handler?.tileTapped(number) }
    return tile
  }
}
