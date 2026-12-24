// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs

/// Starts the access model in its interactor's scope, and stops it with the scope. The app's root
/// builds it and starts it from the root interactor.
public final class PremiumAccessWorker: Worker {

  /// The model the worker runs, for the app's components.
  public let model: PremiumAccessModel

  public init(model: PremiumAccessModel) {
    self.model = model
    super.init()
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
