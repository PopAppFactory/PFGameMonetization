// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import Foundation
import ModaalSpriteKitRIBs
import PFGameMonetizationSpriteKitRIBs

protocol GateDependency: Dependency {
  var textures: PlaygroundTextures { get }
  var premiumSkin: PremiumSkin { get }
}

protocol GateBuildable: Buildable {
  func build(withListener listener: GateListener) -> GateRouting
}

final class GateBuilder: Builder<GateDependency>, GateBuildable {

  init(dependency: GateDependency, now: @escaping () -> Date = Date.init) {
    self.now = now
    super.init(dependency: dependency)
  }

  func build(withListener listener: GateListener) -> GateRouting {
    let node = GateNode(skin: dependency.premiumSkin, textures: dependency.textures)
    let interactor = GateInteractor(presenter: node, now: now)
    interactor.listener = listener
    return GateRouter(interactor: interactor, node: node)
  }

  // MARK: - Private

  private let now: () -> Date
}

/// The playground's gate, as the flow asks for one: its listener's three answers become the
/// flow's.
final class PlaygroundGateAdapter: PremiumGateBuildable {

  init(builder: GateBuildable) {
    self.builder = builder
  }

  func build(withListener listener: PremiumGateListener) -> NodeRouting {
    builder.build(withListener: Listener(listener))
  }

  // MARK: - Private

  private let builder: GateBuildable

  private final class Listener: GateListener {
    weak var premium: PremiumGateListener?

    init(_ premium: PremiumGateListener) {
      self.premium = premium
    }

    func gateDidPass() { premium?.premiumGateDidPass() }
    func gateDidFail() { premium?.premiumGateDidFail() }
    func gateDidClose() { premium?.premiumGateDidClose() }
  }
}
