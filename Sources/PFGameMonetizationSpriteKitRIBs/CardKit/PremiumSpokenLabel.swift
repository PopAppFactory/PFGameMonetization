// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitUtils
import SpriteKit
import UIKit

/// A label that VoiceOver and UI tests can read while it draws an attributed text.
///
/// Once iOS reads the elements of a running app, SpriteKit answers for an `SKLabelNode` from its
/// `text`, which is empty here, and gives a node's `name` where it has no label. So the class keeps
/// its own answers.
final class PremiumSpokenLabel: SKLabelNode, UIAccessibilityIdentification {

  var accessibilityIdentifier: String?
  /// What the label says: its text, without the line ends it is drawn with.
  var spoken = ""
  /// What it says in place of `spoken`, asked each time it is read; nil for `spoken`.
  var spokenInstead: () -> String? = { nil }

  /// Makes the label an element of its own. One that stands on a button is left out: its button
  /// speaks for it.
  func readAloud(as traits: UIAccessibilityTraits, identifier: String) {
    isRead = true
    accessibilityTraits = traits
    accessibilityIdentifier = identifier
  }

  override var isAccessibilityElement: Bool {
    get { isRead }
    set { isRead = newValue }
  }

  override var accessibilityLabel: String? {
    get { spokenInstead() ?? spoken }
    set {}
  }

  // MARK: - Private

  private var isRead = false
}

/// Tells VoiceOver what changed on the screen.
@MainActor
enum VoiceOver {

  /// Posts a notification about a node; a test puts its own in place, to read what is posted.
  static var post: (UIAccessibility.Notification, SKNode?) -> Void = { notification, node in
    UIAccessibility.post(notification: notification, argument: node?.accessibilityStandIn)
  }

  /// The screen has something else on it. VoiceOver goes on at `node`, or at the first element.
  static func screenChanged(to node: SKNode? = nil) {
    post(.screenChanged, node)
  }

  /// The elements were made anew where they stood.
  static func layoutChanged() {
    post(.layoutChanged, nil)
  }
}
