// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation

/// What an app's root builds once a launch: the configuration from its Info.plist, the App Store,
/// what the device keeps, the access model, and this launch's prompt policy.
///
/// The root starts `model` when the app starts, and gives `access`, `policy` and `links` to the
/// screens that open the flow. An app on CombineRIBs builds `PremiumServices` instead, which adds the
/// worker that starts the model.
///
/// A DEBUG build reads `PremiumPilot`'s launch arguments here, and stands `SimulatedPremiumStore` in
/// for the App Store when they set its answers.
public final class PremiumRuntime {

  public let configuration: PremiumConfiguration
  public let store: PremiumStoring
  /// Follows the store and the app's returns to the front, between `start()` and `stop()`.
  public let model: PremiumAccessModel
  /// This launch's: it keeps whether the ended card has shown in it.
  public let policy: PremiumPromptPolicy
  /// What `-PilotPopup` opens on the menu at once; `nil` in a release build.
  public let pilotPrompt: PremiumPrompt?
  /// `-PilotUITest`: the app lists its cards' controls for UI tests; `false` in a release build.
  public let exposesNodesToUITests: Bool

  public var access: PremiumAccessing { model }
  public var links: PremiumLinks { PremiumLinks(configuration: configuration) }

  /// - Parameters:
  ///   - becameActive: Sends each time the app returns to the front; each asks the store
  ///     to validate again.
  ///   - clock: Schedules the wait's limit.
  ///   - keychain: Keeps the earlier buyers' answer.
  public init(
    configuration: PremiumConfiguration = PremiumConfiguration(),
    becameActive: AnyPublisher<Void, Never>,
    clock: PremiumClock = SchedulerPremiumClock(),
    keychain: KeychainPremiumStore = KeychainPremiumStore(),
    defaults: UserDefaults = .standard,
    arguments: [String] = ProcessInfo.processInfo.arguments
  ) {
    let prompts = UserDefaultsPromptStore(defaults: defaults)
    var promptStore: PremiumPromptStoring = prompts
    var earlierBuyerStore: EarlierBuyerStoring = keychain
    var simulated: PremiumStoring?
    var pilotPrompt: PremiumPrompt?
    var exposesNodesToUITests = false

    #if DEBUG
    let pilot = PremiumPilot(arguments: arguments)
    pilot.resetDeviceIfAsked(keychain: keychain, prompts: prompts)
    if let forced = pilot.forcedDeviceStore() {
      promptStore = forced
      earlierBuyerStore = forced
    }
    if pilot.simulatesStore { simulated = SimulatedPremiumStore(answers: pilot.storeAnswers) }
    pilotPrompt = pilot.popup
    exposesNodesToUITests = pilot.exposesNodesToUITests
    #endif

    self.configuration = configuration
    self.pilotPrompt = pilotPrompt
    self.exposesNodesToUITests = exposesNodesToUITests
    store = simulated ?? AppStorePremiumStore(configuration: configuration, earlierBuyerStore: earlierBuyerStore)
    model = PremiumAccessModel(
      store: store,
      promptStore: promptStore,
      clock: clock,
      becameActive: becameActive)
    policy = model.makePromptPolicy()
  }
}
