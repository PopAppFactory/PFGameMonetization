// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation

/// The playground's own settings, kept in `UserDefaults`: the cards' look and the language.
final class PlaygroundSettings {

  enum Language: String, CaseIterable {
    /// The language iOS chose among the app's own.
    case device
    case en
    case de
    case ar
  }

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
  }

  var language: Language {
    get { defaults.string(forKey: Key.language).flatMap(Language.init(rawValue:)) ?? .device }
    set {
      defaults.set(newValue.rawValue, forKey: Key.language)
      changesSubject.send()
    }
  }

  /// Whether the cards use the package's `PlainPremiumSkin` in place of the playground's skin.
  var usesPlainSkin: Bool {
    get { defaults.bool(forKey: Key.plainSkin) }
    set {
      defaults.set(newValue, forKey: Key.plainSkin)
      changesSubject.send()
    }
  }

  var changes: AnyPublisher<Void, Never> { changesSubject.eraseToAnyPublisher() }

  /// Forgets both settings.
  func removeAll() {
    defaults.removeObject(forKey: Key.language)
    defaults.removeObject(forKey: Key.plainSkin)
  }

  // MARK: - Private

  private enum Key {
    static let language = "playground.language"
    static let plainSkin = "playground.plainSkin"
  }

  private let defaults: UserDefaults
  private let changesSubject = PassthroughSubject<Void, Never>()
}
