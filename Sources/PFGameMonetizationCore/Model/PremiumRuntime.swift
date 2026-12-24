// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation

/// What an app's root builds once a launch: the configuration from its Info.plist, the App Store,
/// what the device keeps, the access model, and this launch's prompt policy.
///
/// The root starts `model` when the app starts, and gives `access`, `policy` and `links` to the
/// screens that open the flow. The model ends the free week on the wall clock, so a week counts the
/// time the app is away. An app on CombineRIBs builds `PremiumServices` instead, which adds the
/// worker that starts the model.
///
/// A DEBUG build reads `PremiumPilot`'s launch arguments here, and stands `SimulatedPremiumStore` in
/// for the App Store when they set its answers.
public final class PremiumRuntime {

  public let configuration: PremiumConfiguration
  public let store: PremiumStoring
  /// Follows the store, the free week and the app's returns to the front, between `start()` and
  /// `stop()`.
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
  ///   - becameActive: Sends each time the app returns to the front; each rechecks the free week and
  ///     the store.
  ///   - clock: Schedules the free week's end and the wait's limit.
  ///   - keychain: Keeps the free week's end and the earlier buyers' answer.
  public init(
    configuration: PremiumConfiguration = PremiumConfiguration(),
    becameActive: AnyPublisher<Void, Never>,
    clock: PremiumClock = SchedulerPremiumClock(),
    keychain: KeychainPremiumStore = KeychainPremiumStore(),
    defaults: UserDefaults = .standard,
    arguments: [String] = ProcessInfo.processInfo.arguments
  ) {
    let prompts = UserDefaultsPromptStore(defaults: defaults)
    var trialStore: TrialStoring = keychain
    var promptStore: PremiumPromptStoring = prompts
    var earlierBuyerStore: EarlierBuyerStoring = keychain
    var trialLength = PremiumAccessModel.trialLength
    var simulated: PremiumStoring?
    var pilotPrompt: PremiumPrompt?
    var exposesNodesToUITests = false

    #if DEBUG
    let pilot = PremiumPilot(arguments: arguments)
    pilot.resetDeviceIfAsked(keychain: keychain, prompts: prompts)
    if let forced = pilot.forcedDeviceStore(now: Date()) {
      trialStore = forced
      promptStore = forced
      earlierBuyerStore = forced
    }
    if let length = pilot.trialLength { trialLength = length }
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
      trialStore: trialStore,
      promptStore: promptStore,
      clock: clock,
      becameActive: becameActive,
      trialLength: trialLength)
    policy = model.makePromptPolicy()
  }
}
