// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs
import PFGameMonetizationSpriteKitRIBs

protocol MenuDependency: PremiumFlowDependency, SettingsDependency {
  var textures: PlaygroundTextures { get }
  /// The card `-PilotPopup` opens at once, for screenshots.
  var pilotPrompt: PremiumPrompt? { get }
}

protocol MenuBuildable: Buildable {
  func build(withListener listener: MenuListener) -> MenuRouting
}

final class MenuBuilder: Builder<MenuDependency>, MenuBuildable {

  func build(withListener listener: MenuListener) -> MenuRouting {
    let dependency = dependency
    let scene = MenuScene(
      textures: dependency.textures, skin: { dependency.premiumSkin }, clock: dependency.premiumClock)
    let interactor = MenuInteractor(
      presenter: scene,
      access: dependency.premiumAccess,
      policy: dependency.premiumPromptPolicy,
      clock: dependency.premiumClock,
      pilotPrompt: dependency.pilotPrompt)
    interactor.listener = listener
    return MenuRouter(
      interactor: interactor,
      scene: scene,
      flowBuilder: PremiumFlowBuilder(dependency: dependency),
      settingsBuilder: SettingsBuilder(dependency: dependency))
  }
}
