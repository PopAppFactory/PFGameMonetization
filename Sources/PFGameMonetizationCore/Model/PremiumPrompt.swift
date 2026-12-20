// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// The card a flow opens on.
public enum PremiumFlowEntry: Equatable, Sendable {
  /// The offering: the two plans, each with its free week.
  case start
  /// Premium access is no longer active.
  case ended
  /// The download's record cannot be read for want of a network.
  case offline
  /// The parents' gate, then the system's Manage subscription sheet.
  case manageSubscription
  /// The Premium card, as if past the gate; for screenshots.
  case premium
  /// The pending card; for screenshots.
  case pending
}

/// What a moment in the app calls for.
public enum PremiumPrompt: Equatable, Sendable {
  /// Block the screen behind `PremiumWaitNode`, take `settledAccess()`, and ask again with it.
  case wait
  /// Open the flow on this card.
  case card(PremiumFlowEntry)
}
