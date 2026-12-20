// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitRIBs
import SpriteKit

/// What the card kit lays out against: the scene's size and origin, its safe area, and the regions
/// the app marks as covered, such as a camera, all in the scene's coordinates.
public struct PremiumSceneMetrics: Equatable {
  public var sceneSize: CGSize
  /// The whole scene.
  public var frame: CGRect
  /// The part of the scene clear of system chrome.
  public var safeArea: CGRect
  /// Regions the cards keep off.
  public var coveredRegions: [CGRect]

  public init(sceneSize: CGSize, anchorPoint: CGPoint = .zero, safeArea: CGRect? = nil, coveredRegions: [CGRect] = []) {
    self.sceneSize = sceneSize
    frame = CGRect(
      origin: CGPoint(x: -anchorPoint.x * sceneSize.width, y: -anchorPoint.y * sceneSize.height),
      size: sceneSize)
    self.safeArea = safeArea ?? frame
    self.coveredRegions = coveredRegions
  }

  /// The metrics of a live scene; a `BaseScene` gives its safe area.
  @MainActor
  public init(scene: SKScene, coveredRegions: [CGRect] = []) {
    self.init(
      sceneSize: scene.size,
      anchorPoint: scene.anchorPoint,
      safeArea: (scene as? BaseScene)?.safeAreaFrame,
      coveredRegions: coveredRegions)
  }

  /// The scene's shorter side, which picks the cards' sizes.
  public var shorterSide: CGFloat { min(sceneSize.width, sceneSize.height) }
}
