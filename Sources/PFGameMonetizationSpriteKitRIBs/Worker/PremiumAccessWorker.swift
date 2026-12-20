// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineRIBs
import Foundation
import ModaalAppServices

/// Starts the access model in its interactor's scope, and stops it with the scope. The app's root
/// builds it and starts it from the root interactor.
public final class PremiumAccessWorker: Worker {

  /// The model the worker runs, for the app's components.
  public let model: PremiumAccessModel

  public init(model: PremiumAccessModel) {
    self.model = model
    super.init()
  }

  /// Builds the model, fed each return to the front from `lifecycle`.
  public convenience init(
    store: PremiumStoring,
    trialStore: TrialStoring,
    promptStore: PremiumPromptStoring,
    clock: PremiumClock,
    lifecycle: AppLifecycleObserving,
    now: @escaping () -> Date = Date.init,
    trialLength: TimeInterval = PremiumAccessModel.trialLength
  ) {
    self.init(model: PremiumAccessModel(
      store: store,
      trialStore: trialStore,
      promptStore: promptStore,
      clock: clock,
      now: now,
      becameActive: Self.becameActive(from: lifecycle),
      trialLength: trialLength))
  }

  /// Each `.didBecomeActive` of the app's lifecycle.
  public static func becameActive(from lifecycle: AppLifecycleObserving) -> AnyPublisher<Void, Never> {
    lifecycle.appLifecycle
      .filter { $0 == .didBecomeActive }
      .map { _ in () }
      .eraseToAnyPublisher()
  }

  public override func didStart(_ interactorScope: InteractorScope) {
    super.didStart(interactorScope)
    model.start()
  }

  public override func didStop() {
    super.didStop()
    model.stop()
  }
}
