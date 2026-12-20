// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import Security

/// Keeps the free week's end and the download's verified answer in the Keychain.
///
/// Each answer is a generic password under the service `<bundle ID>.premium`, with the accounts
/// `freeWeekEnd` and `earlierBuyer`, readable after the device's first unlock and never moved to
/// another device. A Keychain item outlives the app's deletion, so a reinstall restarts neither the
/// week nor the check.
public final class KeychainPremiumStore: TrialStoring, EarlierBuyerStoring {

  public static let trialEndAccount = "freeWeekEnd"
  public static let earlierBuyerAccount = "earlierBuyer"

  /// - Parameter service: The items' service; by default the main bundle's ID and `.premium`.
  public convenience init(service: String = KeychainPremiumStore.defaultService) {
    self.init(items: SecurityKeychainItems(service: service))
  }

  init(items: KeychainItems) {
    self.items = items
  }

  public static var defaultService: String {
    "\(Bundle.main.bundleIdentifier ?? "PFGameMonetization").premium"
  }

  // MARK: - TrialStoring

  public var trialEnd: Date? {
    guard let text = items.string(for: Self.trialEndAccount), let seconds = TimeInterval(text) else {
      return nil
    }
    return Date(timeIntervalSince1970: seconds)
  }

  public func setTrialEnd(_ end: Date) {
    items.set(String(end.timeIntervalSince1970), for: Self.trialEndAccount)
  }

  // MARK: - EarlierBuyerStoring

  public var isEarlierBuyer: Bool? {
    switch items.string(for: Self.earlierBuyerAccount) {
    case "true": true
    case "false": false
    default: nil
    }
  }

  public func setEarlierBuyer(_ isEarlierBuyer: Bool) {
    items.set(isEarlierBuyer ? "true" : "false", for: Self.earlierBuyerAccount)
  }

  /// Deletes both items, so the next launch is a first one.
  public func removeAll() {
    items.remove(Self.trialEndAccount)
    items.remove(Self.earlierBuyerAccount)
  }

  // MARK: - Private

  private let items: KeychainItems
}

/// The Keychain calls the store makes, so the package's tests can run without a host app, where
/// the Keychain answers `errSecMissingEntitlement`.
protocol KeychainItems: AnyObject {
  func string(for account: String) -> String?
  func set(_ value: String, for account: String)
  func remove(_ account: String)
}

/// Generic passwords under one service.
final class SecurityKeychainItems: KeychainItems {

  init(service: String) {
    self.service = service
  }

  func string(for account: String) -> String? {
    var query = item(account)
    query[kSecReturnData as String] = true
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    var result: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
          let data = result as? Data
    else { return nil }
    return String(data: data, encoding: .utf8)
  }

  func set(_ value: String, for account: String) {
    let data = Data(value.utf8)
    let update = [kSecValueData as String: data]
    if SecItemUpdate(item(account) as CFDictionary, update as CFDictionary) == errSecItemNotFound {
      var added = item(account)
      added[kSecValueData as String] = data
      added[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
      SecItemAdd(added as CFDictionary, nil)
    }
  }

  func remove(_ account: String) {
    SecItemDelete(item(account) as CFDictionary)
  }

  private let service: String

  private func item(_ account: String) -> [String: Any] {
    [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]
  }
}
