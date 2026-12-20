// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs
import SpriteKit

/// The flow's router: the gate over the cards.
public protocol PremiumFlowRouting: NodeRouting {
  /// Attaches the parents' gate over the flow, unless it is up already.
  func routeToGate()
  /// Detaches the gate, if it is up.
  func dismissGate()
}

/// What the flow's interactor is to its router.
protocol PremiumFlowInteractable: Interactable, PremiumGateListener {
  var router: PremiumFlowRouting? { get set }
  var listener: PremiumFlowListener? { get set }
}

/// Where the flow's node hangs the gate.
public protocol PremiumFlowViewControllable: NodeControllable {
  /// The node the gate is added to.
  var gateParent: SKNode { get }
  /// Readies the gate's node before it is added to `gateParent`: puts it over the cards.
  func placeGate(_ gate: NodeControllable)
}

final class PremiumFlowRouter: Router<PremiumFlowInteractable>, PremiumFlowRouting {

  let node: NodeControllable

  init(interactor: PremiumFlowInteractable, view: PremiumFlowViewControllable, gateBuilder: PremiumGateBuildable) {
    self.view = view
    self.node = view
    self.gateBuilder = gateBuilder
    super.init(interactor: interactor)
    interactor.router = self
  }

  func routeToGate() {
    guard gate == nil else { return }
    let gate = gateBuilder.build(withListener: interactor)
    view.placeGate(gate.node)
    attachNode(gate, in: view.gateParent)
    self.gate = gate
  }

  func dismissGate() {
    guard let gate else { return }
    self.gate = nil
    detachNode(gate)
  }

  // MARK: - Internal (read by the tests)

  private(set) var gate: NodeRouting?

  // MARK: - Private

  private let view: PremiumFlowViewControllable
  private let gateBuilder: PremiumGateBuildable
}
