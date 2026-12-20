// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// Keeps whether the start card has closed, under `PFGameMonetization.startCardClosed`.
///
/// A reinstall clears it, so a reinstalled app offers the plans once more.
public final class UserDefaultsPromptStore: PremiumPromptStoring {

  public static let key = "PFGameMonetization.startCardClosed"

  public init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
  }

  public var startCardClosed: Bool {
    defaults.bool(forKey: Self.key)
  }

  public func setStartCardClosed() {
    defaults.set(true, forKey: Self.key)
  }

  /// Deletes the key, so the next launch is a first one.
  public func removeAll() {
    defaults.removeObject(forKey: Self.key)
  }

  private let defaults: UserDefaults
}
