// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalAppServices
import PFGameMonetizationSpriteKitRIBs

/// The root: it starts the app services and the access worker, then opens the menu.
final class RootInteractor: Interactor, RootInteractable {

  weak var router: RootRouting?

  init(
    inboundAppServices: InboundAppServicesWorker,
    outboundAppServices: OutboundAppServicesWorker,
    accessWorker: PremiumAccessWorker
  ) {
    self.inboundAppServices = inboundAppServices
    self.outboundAppServices = outboundAppServices
    self.accessWorker = accessWorker
    super.init()
  }

  override func didBecomeActive() {
    super.didBecomeActive()
    inboundAppServices.start(self)
    outboundAppServices.start(self)
    accessWorker.start(self)
    router?.routeToMenu()
  }

  // MARK: - MenuListener

  func menuWantsToPlay() {
    router?.routeToGame()
  }

  // MARK: - GameListener

  func gameWantsMenu() {
    router?.routeToMenu()
  }

  // MARK: - Private

  private let inboundAppServices: InboundAppServicesWorker
  private let outboundAppServices: OutboundAppServicesWorker
  private let accessWorker: PremiumAccessWorker
}
