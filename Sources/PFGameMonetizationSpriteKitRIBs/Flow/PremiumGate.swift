// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import Foundation
import ModaalSpriteKitRIBs
import SpriteKit

/// What the parents' gate tells the flow. Each app adapts its own gate's listener to these three.
public protocol PremiumGateListener: AnyObject {
  /// A grown-up passed: the flow goes on with what was asked.
  func premiumGateDidPass()
  /// The answer was wrong: the card comes back, and nothing is bought.
  func premiumGateDidFail()
  /// The gate was closed: the card comes back, and nothing is bought.
  func premiumGateDidClose()
}

/// Builds the app's parents' gate as a node RIB. The flow's router attaches it over the card, and
/// detaches it when the listener answers. The flow does not lay the gate out: one that waits for its
/// scene to do so asks for it here.
///
/// While the gate is up VoiceOver finds only what is on it. A gate on `PremiumPopoverHost` also tells
/// VoiceOver when it is up and when it has gone; any other posts `.screenChanged` for both itself.
public protocol PremiumGateBuildable: AnyObject {
  func build(withListener listener: PremiumGateListener) -> NodeRouting
}

/// For an app that is not for children: give it as `premiumGateBuilder`, and the flow raises no gate.
/// The card stays up: a price opens the App Store's sheet over it, a link opens its page, and Get
/// Premium brings the Premium card. Manage subscription opens the App Store's sheet at once.
///
/// An app in the App Store's Kids category keeps a gate: Apple asks for one in front of purchases and
/// of links out of the app.
public final class PremiumNoGate: PremiumGateBuildable {

  public init() {}

  /// A gate without a picture that lets everybody pass, for a caller that attaches one. The flow does
  /// not.
  public func build(withListener listener: PremiumGateListener) -> NodeRouting {
    PremiumGateRouter(interactor: OpenGateInteractor(listener: listener), node: onMain { SKNode() })
  }
}

private final class OpenGateInteractor: Interactor {

  init(listener: PremiumGateListener) {
    self.listener = listener
    super.init()
  }

  override func didBecomeActive() {
    super.didBecomeActive()
    // The caller is still attaching the gate, and could not take it down yet.
    DispatchQueue.main.async { [weak self] in
      guard let self, self.isActive else { return }
      self.listener?.premiumGateDidPass()
    }
  }

  private weak var listener: PremiumGateListener?
}

/// The router of the package's own gates: a node, and nothing under it.
final class PremiumGateRouter: Router<Interactable>, NodeRouting {

  let node: NodeControllable

  init(interactor: Interactable, node: NodeControllable) {
    self.node = node
    super.init(interactor: interactor)
  }
}
