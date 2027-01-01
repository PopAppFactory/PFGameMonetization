// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// Gives the cards every text, in the language the app shows.
///
/// The app's four texts come from the app. A generic text comes from the app's override; else
/// from `Premium.xcstrings` in the language; else in its base language, `pt` for `pt-BR`; else
/// in English. The lookup opens the language's `.lproj` in the core's bundle, so the texts follow
/// a language chosen in the app, and formats with the language's locale.
public struct PremiumTexts {

  public init(provider: PremiumTextProviding, bundle: Bundle = .premiumCore) {
    self.provider = provider
    self.bundle = bundle
  }

  /// The language the app shows.
  public var language: String { provider.language }

  public var isRightToLeft: Bool { provider.isRightToLeft }

  /// Whether the Premium card's two plans have their terms under them.
  public var premiumHasTerms: Bool { provider.premiumHasTerms }

  /// One of the app's four texts.
  public func text(_ text: PremiumAppText) -> String {
    provider.text(text)
  }

  /// A generic text.
  public func text(_ text: PremiumText) -> String {
    if let override = provider.override(text), !override.isEmpty {
      return override
    }
    let resource = text.resource
    let key = String(describing: resource.key)
    let language = language
    for candidate in Self.candidates(for: language) {
      if let format = format(key, in: candidate) {
        return String(format: format, locale: Locale(identifier: language), arguments: resource.arguments.map(\.value))
      }
    }
    return key
  }

  /// The catalogue's language that `language` reads from: itself, its base language, or English.
  public func catalogueLanguage(for language: String) -> String {
    Self.candidates(for: language).first { lproj($0) != nil } ?? "en"
  }

  /// Whether a language is written right to left.
  public static func isRightToLeft(_ language: String) -> Bool {
    Locale.Language(identifier: language).characterDirection == .rightToLeft
  }

  /// The languages `Premium.xcstrings` holds.
  public static let catalogueLanguages = [
    "ar", "da", "de", "en", "es", "fi", "fr", "hu", "id", "it", "ja",
    "ko", "nb", "nl", "pl", "pt", "ru", "sv", "tr", "uk", "vi", "zh-Hans",
  ]

  // MARK: - Private

  private static let missing = "\u{0}missing"

  private let provider: PremiumTextProviding
  private let bundle: Bundle

  private func lproj(_ language: String) -> Bundle? {
    bundle.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:))
  }

  private func format(_ key: String, in language: String) -> String? {
    guard let lproj = lproj(language) else { return nil }
    let value = lproj.localizedString(forKey: key, value: Self.missing, table: "Premium")
    return value == Self.missing ? nil : value
  }

  /// `zh-Hans-CN` gives `zh-Hans-CN`, `zh-Hans`, `zh` and `en`; `pt_BR` gives `pt-BR`, `pt-Latn`, `pt`
  /// and `en`.
  static func candidates(for language: String) -> [String] {
    let identifier = language.replacingOccurrences(of: "_", with: "-")
    var candidates = [identifier]
    let parts = Locale.Language(identifier: identifier).maximalIdentifier.split(separator: "-").map(String.init)
    if let code = parts.first {
      if parts.count > 1, parts[1].count == 4 {
        candidates.append("\(code)-\(parts[1])")
      }
      candidates.append(code)
    }
    candidates.append("en")
    var seen = Set<String>()
    return candidates.filter { seen.insert($0).inserted }
  }
}
