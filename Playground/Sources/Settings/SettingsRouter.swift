// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs

protocol SettingsInteractable: Interactable {}

final class SettingsRouter: Router<SettingsInteractable>, SettingsRouting {

  let node: NodeControllable

  init(interactor: SettingsInteractable, node: NodeControllable) {
    self.node = node
    super.init(interactor: interactor)
  }
}
