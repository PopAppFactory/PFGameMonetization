// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs
import PFGameMonetizationSpriteKitRIBs
import SpriteKit

protocol GameInteractable: Interactable, PremiumFlowListener {
  var router: GameRouting? { get set }
  var listener: GameListener? { get set }
}

protocol GameSceneControllable: SceneControllable {
  var popupLayer: SKNode { get }
}

final class GameRouter: Router<GameInteractable>, GameRouting {

  var scene: SceneControllable { gameScene }

  init(interactor: GameInteractable, scene: GameSceneControllable, flowBuilder: PremiumFlowBuildable) {
    gameScene = scene
    self.flowBuilder = flowBuilder
    super.init(interactor: interactor)
    interactor.router = self
  }

  var isShowingFlow: Bool { firstChild(ofType: PremiumFlowRouting.self) != nil }

  func routeToFlow(_ entry: PremiumFlowEntry) {
    guard !isShowingFlow else { return }
    let flow = flowBuilder.build(withListener: interactor, entry: entry)
    attachNode(flow, in: gameScene.popupLayer)
  }

  func dismissFlow() {
    guard let flow = firstChild(ofType: PremiumFlowRouting.self) else { return }
    detachNode(flow)
  }

  // MARK: - Private

  private let gameScene: GameSceneControllable
  private let flowBuilder: PremiumFlowBuildable
}
