// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// The app's side of the texts: its four, the language it shows, and its own wording of any
/// generic text.
public protocol PremiumTextProviding: AnyObject {
  /// One of the app's four texts, in `language`.
  func text(_ text: PremiumAppText) -> String
  /// A language ID, such as `uk` or `zh-Hans`. By default the language iOS chose among the app's
  /// own: `Bundle.main.preferredLocalizations.first`. An app that lets the player choose returns
  /// the choice.
  var language: String { get }
  /// The app's own wording of a generic text, or `nil` for the catalogue's. An app that shows a
  /// language the catalogue lacks words all 20 here.
  func override(_ text: PremiumText) -> String?
  /// Whether `language` is written right to left. By default its character direction says.
  var isRightToLeft: Bool { get }
  /// Whether the Premium card words its two plans as the start card does: the price on the button,
  /// and the plan's terms under it. By default each button names its plan, as in "$1.99/month
  /// (subscription)", and has no terms.
  var premiumHasTerms: Bool { get }
}

public extension PremiumTextProviding {
  var language: String {
    Bundle.main.preferredLocalizations.first ?? "en"
  }

  func override(_ text: PremiumText) -> String? {
    nil
  }

  var isRightToLeft: Bool {
    PremiumTexts.isRightToLeft(language)
  }

  var premiumHasTerms: Bool {
    false
  }
}
