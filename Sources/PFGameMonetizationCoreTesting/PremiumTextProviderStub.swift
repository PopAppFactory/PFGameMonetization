// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import Foundation

/// Answers each `PremiumAppText` with its case's name, in the language the test sets, with the
/// overrides the test sets.
public final class PremiumTextProviderStub: PremiumTextProviding {

  public var language: String
  public var overrides: [PremiumText: String] = [:]
  /// `nil` reads the language's character direction.
  public var rightToLeft: Bool?
  public var premiumHasTerms = false

  public init(language: String = "en") {
    self.language = language
  }

  public func text(_ text: PremiumAppText) -> String {
    text.rawValue
  }

  public func override(_ text: PremiumText) -> String? {
    overrides[text]
  }

  public var isRightToLeft: Bool {
    rightToLeft ?? PremiumTexts.isRightToLeft(language)
  }
}
#endif
