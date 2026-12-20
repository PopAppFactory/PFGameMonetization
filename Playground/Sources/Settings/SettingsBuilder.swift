// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import PFGameMonetizationSpriteKitRIBs

protocol SettingsDependency: Dependency {
  var textures: PlaygroundTextures { get }
  var premiumSkin: PremiumSkin { get }
  var premiumAccess: PremiumAccessing { get }
  var settings: PlaygroundSettings { get }
}

protocol SettingsBuildable: Buildable {
  func build(withListener listener: SettingsListener) -> SettingsRouting
}

final class SettingsBuilder: Builder<SettingsDependency>, SettingsBuildable {

  func build(withListener listener: SettingsListener) -> SettingsRouting {
    let node = SettingsNode(skin: dependency.premiumSkin, textures: dependency.textures)
    let interactor = SettingsInteractor(presenter: node, access: dependency.premiumAccess, settings: dependency.settings)
    interactor.listener = listener
    return SettingsRouter(interactor: interactor, node: node)
  }
}
