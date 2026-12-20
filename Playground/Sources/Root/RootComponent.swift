// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import Foundation
import ModaalAppServices
import PFGameMonetizationSpriteKitRIBs
import UIKit

/// What the playground builds once, at its root, as an app linking the package does: the store,
/// what the device keeps, the clock, the access model and its worker, the policy for this launch,
/// the texts, the skins and the gate.
final class RootComponent: Component<EmptyDependency> {

  let inboundAppServices = InboundAppServicesWorker()
  let outboundAppServices = OutboundAppServicesWorker()
  let settings: PlaygroundSettings
  let configuration: PremiumConfiguration
  let premiumClock: PremiumClock = SchedulerPremiumClock()
  let store: PremiumStoring
  let accessWorker: PremiumAccessWorker
  let pilotPopup: PlaygroundPopup?
  let textures: PlaygroundTextures
  /// `-PilotUITest`: the root lists the named nodes for UI tests.
  let exposesNodesToUITests: Bool
  /// The root view, for the window scene Manage subscription opens in.
  weak var viewController: UIViewController?

  @MainActor
  init(arguments: [String] = ProcessInfo.processInfo.arguments, defaults: UserDefaults = .standard) {
    settings = PlaygroundSettings(defaults: defaults)
    configuration = PremiumConfiguration()
    pilotPopup = PlaygroundPopup.fromArguments(arguments)
    textures = PlaygroundTextures()

    let keychain = KeychainPremiumStore()
    let prompts = UserDefaultsPromptStore(defaults: defaults)
    var trialStore: TrialStoring = keychain
    var promptStore: PremiumPromptStoring = prompts
    var earlierBuyerStore: EarlierBuyerStoring = keychain
    var trialLength = PremiumAccessModel.trialLength
    var store: PremiumStoring?
    var exposesNodesToUITests = false

    #if DEBUG
    let pilot = PremiumPilot(arguments: arguments)
    exposesNodesToUITests = pilot.exposesNodesToUITests
    pilot.resetDeviceIfAsked(keychain: keychain, prompts: prompts)
    if pilot.resetsDevice { settings.removeAll() }
    if let forced = pilot.forcedDeviceStore(now: Date()) {
      trialStore = forced
      promptStore = forced
      earlierBuyerStore = forced
    }
    if let length = pilot.trialLength { trialLength = length }
    if pilot.simulatesStore || pilotPopup != nil {
      store = SimulatedPremiumStore(answers: pilot.storeAnswers)
    }
    #endif

    self.exposesNodesToUITests = exposesNodesToUITests
    self.store = store ?? AppStorePremiumStore(configuration: configuration, earlierBuyerStore: earlierBuyerStore)
    accessWorker = PremiumAccessWorker(
      store: self.store,
      trialStore: trialStore,
      promptStore: promptStore,
      clock: premiumClock,
      lifecycle: inboundAppServices,
      trialLength: trialLength)
    super.init(dependency: EmptyComponent())
  }

  // MARK: - Shared

  lazy var premiumPromptPolicy: PremiumPromptPolicy = accessWorker.model.makePromptPolicy()

  @MainActor
  lazy var playgroundSkin = PlaygroundSkin(textures: textures, regions: CameraRegions())

  @MainActor
  lazy var plainSkin = PlainPremiumSkin()

  lazy var premiumTextProvider: PremiumTextProviding = PlaygroundTexts(settings: settings)

  lazy var premiumGateBuilder: PremiumGateBuildable = PlaygroundGateAdapter(builder: GateBuilder(dependency: self))
}

extension RootComponent: MenuDependency, GameDependency, GateDependency {

  var premiumAccess: PremiumAccessing { accessWorker.model }

  /// The playground's skin, or the package's plain one when Settings asks for it.
  var premiumSkin: PremiumSkin {
    MainActor.assumeIsolated { settings.usesPlainSkin ? plainSkin : playgroundSkin }
  }

  var premiumLinks: PremiumLinks { PremiumLinks(configuration: configuration) }

  var urlOpener: URLOpening { outboundAppServices }

  var premiumWindowScene: UIWindowScene? {
    MainActor.assumeIsolated { viewController?.view.window?.windowScene }
  }
}
