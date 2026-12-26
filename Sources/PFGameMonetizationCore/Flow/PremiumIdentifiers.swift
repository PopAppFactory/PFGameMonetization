// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

// The accessibility identifiers of the cards, the wait and the pilot's label. The package's cards have them; an app
// that draws its own gives them the same, so that one UI test drives either.

public extension PremiumCard.Kind {
  /// The identifier of the card's title.
  var identifier: String { "premium.card.\(rawValue)" }
}

public extension PremiumCardAction {
  /// The identifier of the control that sends the action. A button's accessibility value is its
  /// terms.
  var identifier: String {
    switch self {
    case .close: "premium.button.close"
    case .choose(.monthly): "premium.button.monthly"
    case .choose(.lifetime): "premium.button.lifetime"
    case .getPremium: "premium.button.getPremium"
    case .buy(.monthly): "premium.button.buyMonthly"
    case .buy(.lifetime): "premium.button.buyLifetime"
    case .ok: "premium.button.ok"
    case .privacy: "premium.link.privacy"
    case .terms: "premium.link.terms"
    case .restore: "premium.link.restore"
    }
  }
}

public enum PremiumIdentifier {
  /// The card's paragraph.
  public static let text = "premium.text"
  /// The wait.
  public static let wait = "premium.wait"
  /// The label that `-PilotShowAccess` shows in a DEBUG build; its value is the access.
  public static let access = "premium.access"
}
