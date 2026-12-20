// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import SpriteKit

extension SKNode {

  /// Lays the node out on its scene once it is in one, and again whenever the scene's size or safe
  /// area changes, checked five times a second. Runs only while the scene is on a screen; a test
  /// lays the node out itself.
  func watchScene(skin: PremiumSkin, layout: @escaping (PremiumSceneMetrics) -> Void) {
    var last: PremiumSceneMetrics?
    let check = SKAction.run { [weak self] in
      guard let scene = self?.scene else { return }
      let metrics = PremiumSceneMetrics(scene: scene, coveredRegions: skin.coveredRegions(in: scene))
      guard metrics != last else { return }
      last = metrics
      layout(metrics)
    }
    run(.repeatForever(.sequence([check, .wait(forDuration: 0.2)])), withKey: "premium.watchScene")
  }
}
