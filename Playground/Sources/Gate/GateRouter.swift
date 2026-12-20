// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs

protocol GateInteractable: Interactable {}

final class GateRouter: Router<GateInteractable>, GateRouting {

  let node: NodeControllable

  init(interactor: GateInteractable, node: NodeControllable) {
    self.node = node
    super.init(interactor: interactor)
  }
}
