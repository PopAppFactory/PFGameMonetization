// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitRIBs
import ModaalSpriteKitSupport
import PFGameMonetizationSpriteKitRIBs
import SpriteKit
import UIKit

/// A playground screen: a flat background, its content laid out in the safe area, and a layer
/// over it for the wait, the premium flow and the popups.
class PlaygroundScene: BaseScene {

  /// The layer the flow, the popups and the wait go in.
  let popupLayer = SKNode()

  override init(size: CGSize = CGSize(width: 1024, height: 768)) {
    super.init(size: size)
    scaleMode = .resizeFill
    anchorPoint = .zero
    backgroundColor = UIColor(red: 0.98, green: 0.93, blue: 0.84, alpha: 1)
    popupLayer.zPosition = 100
    addChild(popupLayer)
  }

  @available(*, unavailable)
  required init?(coder aDecoder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layoutScene() {
    layoutContent(in: safeAreaFrame)
  }

  /// Lays the screen's own nodes out in the safe area.
  func layoutContent(in safeArea: CGRect) {}

  // MARK: - The wait

  /// Covers the screen while access settles.
  func showWait(skin: PremiumSkin, clock: PremiumClock) {
    PremiumWaitNode.show(on: popupLayer, skin: skin, clock: clock, zPosition: 10)
  }

  func hideWait() {
    PremiumWaitNode.hide(from: popupLayer)
  }
}

/// A button from the playground's textures with a title, named for UI tests.
@MainActor
enum PlaygroundButton {

  static func make(
    _ name: String, title: String, size: CGSize, textures: PlaygroundTextures, texture: String = "button",
    fontSize: CGFloat = 26, color: UIColor = .white, action: @escaping () -> Void
  ) -> Button {
    let button = Button(texture: textures.stretched(texture, to: size, caps: 18), size: size, action: action)
    button.setTexture(textures.stretched(texture + "-pressed", to: size, caps: 18), forState: .highlighted)
    button.name = name
    button.accessibilityIdentifier = name
    button.accessibilityLabel = title
    let label = SKLabelNode(text: title)
    label.fontName = playgroundFontName(.semibold)
    label.fontSize = fontSize
    label.fontColor = color
    label.verticalAlignmentMode = .center
    label.horizontalAlignmentMode = .center
    label.zPosition = 1
    label.name = name + ".title"
    button.addChild(label)
    return button
  }

  /// Sets a made button's title.
  static func setTitle(_ title: String, of button: Button) {
    button.accessibilityLabel = title
    (button.childNode(withName: (button.name ?? "") + ".title") as? SKLabelNode)?.text = title
  }
}

/// A label a UI test finds by its name.
final class PlaygroundLabel: SKLabelNode, UIAccessibilityIdentification {
  var accessibilityIdentifier: String?
}

/// A label in the playground's ink, named for UI tests.
@MainActor
func playgroundLabel(_ name: String, size: CGFloat, weight: UIFont.Weight = .regular) -> PlaygroundLabel {
  let label = PlaygroundLabel()
  label.name = name
  label.accessibilityIdentifier = name
  label.fontName = playgroundFontName(weight)
  label.fontSize = size
  label.fontColor = UIColor(red: 0.23, green: 0.2, blue: 0.27, alpha: 1)
  label.verticalAlignmentMode = .center
  label.horizontalAlignmentMode = .center
  return label
}

/// A font SpriteKit finds by name. The system font's own names fall back to Times.
func playgroundFontName(_ weight: UIFont.Weight) -> String {
  switch weight {
  case .bold, .heavy, .black: return "AvenirNext-Bold"
  case .semibold: return "AvenirNext-DemiBold"
  case .medium: return "AvenirNext-Medium"
  default: return "AvenirNext-Regular"
  }
}
