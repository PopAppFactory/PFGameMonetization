// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs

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
/// detaches it when the listener answers.
///
/// While the gate is up VoiceOver finds only what is on it. A gate on `PremiumPopoverHost` also tells
/// VoiceOver when it is up and when it has gone; any other posts `.screenChanged` for both itself.
public protocol PremiumGateBuildable: AnyObject {
  func build(withListener listener: PremiumGateListener) -> NodeRouting
}
