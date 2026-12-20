// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import PFGameMonetizationSpriteKitRIBs
import SpriteKit
import UIKit

/// The cards drawn from the playground's textures, in the system font: a cream card, orange
/// buttons, a round close icon, three tiles under a star over the title, and a turning ring.
final class PlaygroundSkin: PlainPremiumSkin {

  init(textures: PlaygroundTextures, regions: CoveredRegionsReading) {
    self.textures = textures
    self.regions = regions
    super.init(
      cardColor: UIColor(red: 1, green: 0.973, blue: 0.925, alpha: 1),
      accentColor: UIColor(red: 0.85, green: 0.4, blue: 0.16, alpha: 1),
      textColor: UIColor(red: 0.23, green: 0.2, blue: 0.27, alpha: 1),
      washColor: UIColor(red: 0.12, green: 0.08, blue: 0.2, alpha: 0.5))
  }

  /// On a scene with a camera block, as on the iPhone Duo, the card keeps the block's width clear
  /// on both sides, so it stays centred and off the camera.
  override func layout(for metrics: PremiumSceneMetrics) -> PremiumCardLayout {
    var layout = super.layout(for: metrics)
    let blocks = metrics.coveredRegions.map { $0.intersection(metrics.safeArea).width }.filter { $0 > 0 }
    if let block = blocks.max() {
      let width = metrics.safeArea.width - (block + PremiumCardLayout.sideMargin) * 2
      layout.cardWidth = min(layout.cardWidth, width)
      layout.buttonsWidth = min(layout.buttonsWidth, layout.cardWidth - layout.padding * 2)
    }
    return layout
  }

  override func coveredRegions(in scene: SKScene) -> [CGRect] {
    regions.coveredRegions(in: scene)
  }

  override func cardBackground(size: CGSize, cornerRadius: CGFloat) -> SKNode {
    let caps: CGFloat = 28
    return NineSliceNode(
      texture: textures.texture("card"),
      capInsets: UIEdgeInsets(top: caps, left: caps, bottom: caps, right: caps),
      size: size)
  }

  override func buttonTexture(size: CGSize, cornerRadius: CGFloat, pressed: Bool) -> SKTexture {
    textures.stretched(pressed ? "button-pressed" : "button", to: size, caps: 18)
  }

  override func closeIconTexture(side: CGFloat, pressed: Bool) -> SKTexture {
    textures.texture(pressed ? "close-pressed" : "close")
  }

  override func art(height: CGFloat) -> SKNode? {
    let texture = textures.texture("art")
    let size = texture.size()
    guard size.height > 0 else { return nil }
    return SKSpriteNode(texture: texture, size: CGSize(width: size.width * height / size.height, height: height))
  }

  override func activityIndicator(side: CGFloat) -> SKNode {
    let node = SKSpriteNode(texture: textures.texture("spinner"), size: CGSize(width: side, height: side))
    node.run(.repeatForever(.rotate(byAngle: -.pi * 2, duration: 1)))
    return node
  }

  override func color(for role: PremiumTextRole) -> UIColor {
    role == .button ? .white : super.color(for: role)
  }

  override func release() {
    super.release()
    textures.releaseStretched()
  }

  // MARK: - Private

  private let textures: PlaygroundTextures
  private let regions: CoveredRegionsReading
}

/// Where hardware covers a scene's display.
@MainActor
protocol CoveredRegionsReading: AnyObject {
  /// In the scene's coordinates, y up.
  func coveredRegions(in scene: SKScene) -> [CGRect]
}

/// The camera blocks iOS 27.1 reports as occlusion regions, as on the iPhone Duo; none before.
final class CameraRegions: CoveredRegionsReading {

  func coveredRegions(in scene: SKScene) -> [CGRect] {
    guard #available(iOS 27.1, *), let view = scene.view else { return [] }
    return view.reservedRegions(kind: .occlusion, options: .includeInactive)
      .filter(\.isActive)
      .map { region in
        // The view's y runs down and the scene's up; the scene fills the view.
        let bottomLeft = scene.convertPoint(fromView: CGPoint(x: region.frame.minX, y: region.frame.maxY))
        let topRight = scene.convertPoint(fromView: CGPoint(x: region.frame.maxX, y: region.frame.minY))
        return CGRect(x: bottomLeft.x, y: bottomLeft.y, width: topRight.x - bottomLeft.x, height: topRight.y - bottomLeft.y)
      }
  }
}
