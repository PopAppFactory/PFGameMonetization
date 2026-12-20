// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import PFGameMonetizationSpriteKitRIBs

/// A card `-PilotPopup` opens on the menu at once, for screenshots.
enum PlaygroundPopup: String, CaseIterable {
  case trialStart, trialEnded, premium, pending, offline, wait

  /// The prompt it stands for.
  var prompt: PremiumPrompt {
    switch self {
    case .trialStart: .card(.start)
    case .trialEnded: .card(.ended)
    case .premium: .card(.premium)
    case .pending: .card(.pending)
    case .offline: .card(.offline)
    case .wait: .wait
    }
  }

  /// The value of `-PilotPopup`, in a DEBUG build.
  static func fromArguments(_ arguments: [String] = ProcessInfo.processInfo.arguments) -> PlaygroundPopup? {
    #if DEBUG
    guard let index = arguments.firstIndex(of: "-PilotPopup"), arguments.indices.contains(index + 1) else { return nil }
    return PlaygroundPopup(rawValue: arguments[index + 1])
    #else
    return nil
    #endif
  }
}
