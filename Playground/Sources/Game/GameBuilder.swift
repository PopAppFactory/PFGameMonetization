// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import PFGameMonetizationSpriteKitRIBs

protocol GameDependency: PremiumFlowDependency {
  var textures: PlaygroundTextures { get }
}

protocol GameBuildable: Buildable {
  func build(withListener listener: GameListener) -> GameRouting
}

final class GameBuilder: Builder<GameDependency>, GameBuildable {

  func build(withListener listener: GameListener) -> GameRouting {
    let dependency = dependency
    let scene = GameScene(
      textures: dependency.textures, skin: { dependency.premiumSkin }, clock: dependency.premiumClock)
    let interactor = GameInteractor(
      presenter: scene,
      access: dependency.premiumAccess,
      policy: dependency.premiumPromptPolicy,
      clock: dependency.premiumClock)
    interactor.listener = listener
    return GameRouter(interactor: interactor, scene: scene, flowBuilder: PremiumFlowBuilder(dependency: dependency))
  }
}
