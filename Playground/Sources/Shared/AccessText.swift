// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import PFGameMonetizationSpriteKitRIBs

extension PremiumAccess {
  /// What the playground shows of the access, in English.
  var playgroundText: String {
    switch self {
    case .checking: "Access: checking"
    case .offline: "Access: offline"
    case .unverified: "Access: unverified"
    case .notStarted: "Access: free week not started"
    case let .trial(endsOn): "Access: free week until " + endsOn.formatted(date: .abbreviated, time: .shortened)
    case .subscribed: "Access: subscribed"
    case .lifetime: "Access: lifetime"
    case .ended: "Access: ended"
    }
  }

  /// A stable name of the access, for UI tests.
  var playgroundValue: String {
    switch self {
    case .checking: "checking"
    case .offline: "offline"
    case .unverified: "unverified"
    case .notStarted: "notStarted"
    case .trial: "trial"
    case .subscribed: "subscribed"
    case .lifetime: "lifetime"
    case .ended: "ended"
    }
  }
}
