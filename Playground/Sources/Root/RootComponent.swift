// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineRIBs
import Foundation
import ModaalAppServices
import PFGameMonetizationSpriteKitRIBs
import UIKit

/// What the playground builds once, at its root, as an app linking the package does: the package's
/// services, the clock, the texts, the skins and the gate.
final class RootComponent: Component<EmptyDependency> {

  let inboundAppServices = InboundAppServicesWorker()
  let outboundAppServices = OutboundAppServicesWorker()
  let settings: PlaygroundSettings
  /// The App Store, what the device keeps, the access model's worker and this launch's policy.
  let premium: PremiumServices
  let premiumClock: PremiumClock = SchedulerPremiumClock()
  let textures: PlaygroundTextures
  /// The root view, for the window scene Manage subscription opens in.
  weak var viewController: UIViewController?

  @MainActor
  init(arguments: [String] = ProcessInfo.processInfo.arguments, defaults: UserDefaults = .standard) {
    settings = PlaygroundSettings(defaults: defaults)
    textures = PlaygroundTextures()
    #if DEBUG
    if PremiumPilot(arguments: arguments).resetsDevice { settings.removeAll() }
    #endif
    premium = PremiumServices(
      becameActive: inboundAppServices.appLifecycle
        .filter { $0 == .didBecomeActive }
        .map { _ in () }
        .eraseToAnyPublisher(),
      clock: premiumClock, defaults: defaults, arguments: arguments)
    super.init(dependency: EmptyComponent())
  }

  // MARK: - Shared

  @MainActor
  lazy var playgroundSkin = PlaygroundSkin(textures: textures, regions: CameraRegions())

  @MainActor
  lazy var plainSkin = PlainPremiumSkin()

  lazy var premiumTextProvider: PremiumTextProviding = PlaygroundTexts(settings: settings)

  lazy var premiumGateBuilder: PremiumGateBuildable = PlaygroundGateAdapter(builder: GateBuilder(dependency: self))
}

extension RootComponent: MenuDependency, GameDependency, GateDependency {

  var premiumAccess: PremiumAccessing { premium.access }

  var premiumPromptPolicy: PremiumPromptPolicy { premium.policy }

  /// `-PilotPopup`'s card or wait, which the menu opens at once.
  var pilotPrompt: PremiumPrompt? { premium.pilotPrompt }

  /// The playground's skin, or the package's plain one when Settings asks for it.
  var premiumSkin: PremiumSkin {
    MainActor.assumeIsolated { settings.usesPlainSkin ? plainSkin : playgroundSkin }
  }

  var premiumLinks: PremiumLinks { premium.links }

  var premiumOpenURL: (URL) -> Void { { [outboundAppServices] in outboundAppServices.open($0) } }

  var premiumWindowScene: UIWindowScene? {
    MainActor.assumeIsolated { viewController?.view.window?.windowScene }
  }
}
