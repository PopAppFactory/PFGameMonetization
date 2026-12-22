// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs
import PFGameMonetizationSpriteKitRIBs
import UIKit

/// The SpriteKit view every screen is a scene of.
final class RootViewController: SceneNavigator, RootViewControllable {

  /// Lists the named nodes for UI tests, under `-PilotUITest`. Set it before the view loads.
  var exposesNodesToUITests = false

  override var prefersStatusBarHidden: Bool { true }
  override var prefersHomeIndicatorAutoHidden: Bool { true }

  override func viewDidLoad() {
    super.viewDidLoad()
    skView.ignoresSiblingOrder = false
    skView.isAccessibilityElement = true
    skView.accessibilityTraits = .allowsDirectInteraction
  }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    #if DEBUG
    // The SpriteKit view is the root view, so the list lies on the window, over it.
    if exposesNodesToUITests, accessibilityBridge == nil, let window = view.window {
      skView.isAccessibilityElement = false
      accessibilityBridge = PremiumAccessibilityBridge(
        view: skView, container: window, prefixes: [PremiumAccessibilityBridge.packagePrefix, "playground."])
    }
    #endif
  }

  #if DEBUG
  private var accessibilityBridge: PremiumAccessibilityBridge?
  #endif
}

final class RootBuilder {

  @MainActor
  func build() -> RootRouting {
    let component = RootComponent()
    let viewController = RootViewController()
    viewController.exposesNodesToUITests = component.premium.exposesNodesToUITests
    component.viewController = viewController
    if let store = component.premium.store as? SimulatedPremiumStore {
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
      accessWorker: component.premium.worker)
    return RootRouter(
      interactor: interactor,
      viewController: viewController,
      menuBuilder: MenuBuilder(dependency: component),
      gameBuilder: GameBuilder(dependency: component))
  }
}
