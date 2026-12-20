// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs
import PFGameMonetizationSpriteKitRIBs
import UIKit

/// The SpriteKit view every screen is a scene of.
final class RootViewController: SceneNavigator, RootViewControllable {

  override var prefersStatusBarHidden: Bool { true }
  override var prefersHomeIndicatorAutoHidden: Bool { true }

  override func viewDidLoad() {
    super.viewDidLoad()
    skView.ignoresSiblingOrder = false
    skView.isAccessibilityElement = true
    skView.accessibilityTraits = .allowsDirectInteraction
  }
}

final class RootBuilder {

  @MainActor
  func build() -> RootRouting {
    let component = RootComponent()
    let viewController = RootViewController()
    component.viewController = viewController
    if let store = component.store as? SimulatedPremiumStore {
      store.onManageSubscriptions = { [weak viewController] in
        let alert = UIAlertController(
          title: "Manage subscription", message: "The simulated store has no sheet to show.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        viewController?.present(alert, animated: true)
      }
    }
    let interactor = RootInteractor(
      inboundAppServices: component.inboundAppServices,
      outboundAppServices: component.outboundAppServices,
      accessWorker: component.accessWorker)
    return RootRouter(
      interactor: interactor,
      viewController: viewController,
      menuBuilder: MenuBuilder(dependency: component),
      gameBuilder: GameBuilder(dependency: component))
  }
}
