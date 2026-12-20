// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import CombineRIBs
import ModaalSpriteKitRIBs
import SpriteKit

/// A parents' gate a test answers: `pass()`, `fail()` or `close()` tells the last gate's listener.
@MainActor
public final class PremiumGateBuilderStub: @preconcurrency PremiumGateBuildable {

  /// The gate node's name.
  public nonisolated static let identifier = "premium.gate.stub"

  /// How many gates were built.
  public private(set) var builds = 0
  /// The last gate built.
  public private(set) var router: NodeRouting?

  public init() {}

  public func build(withListener listener: PremiumGateListener) -> NodeRouting {
    builds += 1
    self.listener = listener
    let node = SKNode()
    node.name = Self.identifier
    let router = GateRouter(interactor: Interactor(), node: node)
    self.router = router
    return router
  }

  public func pass() {
    listener?.premiumGateDidPass()
  }

  public func fail() {
    listener?.premiumGateDidFail()
  }

  public func close() {
    listener?.premiumGateDidClose()
  }

  // MARK: - Private

  private weak var listener: PremiumGateListener?
}

private final class GateRouter: Router<Interactable>, NodeRouting {
  let node: NodeControllable

  init(interactor: Interactable, node: SKNode) {
    self.node = node
    super.init(interactor: interactor)
  }
}
#endif
