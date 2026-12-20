// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs
import SpriteKit
import UIKit

protocol RootInteractable: Interactable, MenuListener, GameListener {
  var router: RootRouting? { get set }
}

protocol RootViewControllable: ViewControllable, SceneNavigable {}

protocol RootRouting: LaunchRouting {
  func routeToMenu()
  func routeToGame()
}

final class RootRouter: LaunchRouter<RootInteractable, RootViewControllable>, RootRouting {

  init(
    interactor: RootInteractable,
    viewController: RootViewControllable,
    menuBuilder: MenuBuildable,
    gameBuilder: GameBuildable
  ) {
    self.menuBuilder = menuBuilder
    self.gameBuilder = gameBuilder
    super.init(interactor: interactor, viewController: viewController)
    interactor.router = self
  }

  func routeToMenu() {
    guard firstChild(ofType: MenuRouting.self) == nil else { return }
    let menu = menuBuilder.build(withListener: interactor)
    present(menu, direction: .right)
  }

  func routeToGame() {
    guard firstChild(ofType: GameRouting.self) == nil else { return }
    let game = gameBuilder.build(withListener: interactor)
    present(game, direction: .left)
  }

  // MARK: - Private

  private let menuBuilder: MenuBuildable
  private let gameBuilder: GameBuildable

  private func present(_ screen: SceneRouting, direction: SKTransitionDirection) {
    let outgoing = children.first
    attachChild(screen)
    let transition = outgoing == nil ? nil : SKTransition.push(with: direction, duration: 0.2)
    viewController.presentScene(screen.scene, transition: transition) { [weak self] in
      guard let self, let outgoing else { return }
      self.detachChild(outgoing)
    }
  }
}
