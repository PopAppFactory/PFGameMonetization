// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs
import PFGameMonetizationSpriteKitRIBs
import SpriteKit

protocol MenuInteractable: Interactable, PremiumFlowListener, SettingsListener {
  var router: MenuRouting? { get set }
  var listener: MenuListener? { get set }
}

protocol MenuSceneControllable: SceneControllable {
  var popupLayer: SKNode { get }
}

final class MenuRouter: Router<MenuInteractable>, MenuRouting {

  var scene: SceneControllable { menuScene }

  init(
    interactor: MenuInteractable,
    scene: MenuSceneControllable,
    flowBuilder: PremiumFlowBuildable,
    settingsBuilder: SettingsBuildable
  ) {
    menuScene = scene
    self.flowBuilder = flowBuilder
    self.settingsBuilder = settingsBuilder
    super.init(interactor: interactor)
    interactor.router = self
  }

  var isShowingPopup: Bool { !children.isEmpty }

  func routeToFlow(_ entry: PremiumFlowEntry) {
    guard firstChild(ofType: PremiumFlowRouting.self) == nil else { return }
    let flow = flowBuilder.build(withListener: interactor, entry: entry)
    attachNode(flow, in: menuScene.popupLayer)
  }

  func dismissFlow() {
    guard let flow = firstChild(ofType: PremiumFlowRouting.self) else { return }
    detachNode(flow)
  }

  func routeToSettings() {
    guard firstChild(ofType: SettingsRouting.self) == nil else { return }
    let settings = settingsBuilder.build(withListener: interactor)
    attachNode(settings, in: menuScene.popupLayer)
  }

  func dismissSettings() {
    guard let settings = firstChild(ofType: SettingsRouting.self) else { return }
    detachNode(settings)
  }

  // MARK: - Private

  private let menuScene: MenuSceneControllable
  private let flowBuilder: PremiumFlowBuildable
  private let settingsBuilder: SettingsBuildable
}
