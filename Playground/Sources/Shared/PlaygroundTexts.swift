// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import PFGameMonetizationSpriteKitRIBs

/// The playground's four texts, in English, German and Arabic, in the language Settings chose.
/// The package's 19 generic texts follow the same language.
final class PlaygroundTexts: PremiumTextProviding {

  init(settings: PlaygroundSettings, bundle: Bundle = .main) {
    self.settings = settings
    self.bundle = bundle
  }

  var language: String {
    switch settings.language {
    case .device: bundle.preferredLocalizations.first ?? "en"
    case .en, .de, .ar: settings.language.rawValue
    }
  }

  func text(_ text: PremiumAppText) -> String {
    let language = Self.texts[language] == nil ? "en" : language
    return Self.texts[language]?[text] ?? ""
  }

  static let texts: [String: [PremiumAppText: String]] = [
    "en": [
      .startTitle: "Try Monetization Playground Premium free for 7 days",
      .startText: "Play both levels and every round to come.",
      .premiumTitle: "Monetization Playground Premium: every level, every round",
      .premiumText: "Unlock the second level and all its rounds of numbered tiles.",
    ],
    "de": [
      .startTitle: "Monetization Playground Premium 7 Tage gratis testen",
      .startText: "Spiele beide Level und jede neue Runde.",
      .premiumTitle: "Monetization Playground Premium: jedes Level, jede Runde",
      .premiumText: "Schalte das zweite Level mit all seinen Runden voller Zahlenkacheln frei.",
    ],
    "ar": [
      .startTitle: "جرّب Monetization Playground Premium مجانًا لمدة 7 أيام",
      .startText: "العب المستويين وكل جولة قادمة.",
      .premiumTitle: "Monetization Playground Premium: كل المستويات وكل الجولات",
      .premiumText: "افتح المستوى الثاني وكل جولاته من البلاطات المرقّمة.",
    ],
  ]

  // MARK: - Private

  private let settings: PlaygroundSettings
  private let bundle: Bundle
}
