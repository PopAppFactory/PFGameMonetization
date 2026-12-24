// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import ModaalAppServices

/// `PremiumRuntime` for an app on CombineRIBs: what the root builds once a launch, with the worker
/// that starts the access model.
///
/// The root starts `worker` after the worker whose lifecycle it follows, and gives `access`,
/// `policy` and `links` to the screens that open the flow.
public final class PremiumServices {

  public var configuration: PremiumConfiguration { runtime.configuration }
  public var store: PremiumStoring { runtime.store }
  /// Starts the access model with the root's interactor, and stops it with it.
  public let worker: PremiumAccessWorker
  /// This launch's: it keeps whether the ended card has shown in it.
  public var policy: PremiumPromptPolicy { runtime.policy }
  /// What `-PilotPopup` opens on the menu at once; `nil` in a release build.
  public var pilotPrompt: PremiumPrompt? { runtime.pilotPrompt }
  /// `-PilotUITest`: the root view installs `PremiumAccessibilityBridge`; `false` in a release
  /// build.
  public var exposesNodesToUITests: Bool { runtime.exposesNodesToUITests }

  public var access: PremiumAccessing { runtime.access }
  public var links: PremiumLinks { runtime.links }

  /// - Parameters:
  ///   - lifecycle: Each return to the front rechecks the free week and the store.
  ///   - clock: Schedules the free week's end and the wait's limit.
  ///   - keychain: Keeps the free week's end and the earlier buyers' answer.
  public init(
    configuration: PremiumConfiguration = PremiumConfiguration(),
    lifecycle: AppLifecycleObserving,
    clock: PremiumClock = SchedulerPremiumClock(),
    keychain: KeychainPremiumStore = KeychainPremiumStore(),
    defaults: UserDefaults = .standard,
    arguments: [String] = ProcessInfo.processInfo.arguments
  ) {
    runtime = PremiumRuntime(
      configuration: configuration,
      becameActive: PremiumAccessWorker.becameActive(from: lifecycle),
      clock: clock,
      keychain: keychain,
      defaults: defaults,
      arguments: arguments)
    worker = PremiumAccessWorker(model: runtime.model)
  }

  // MARK: - Private

  private let runtime: PremiumRuntime
}
