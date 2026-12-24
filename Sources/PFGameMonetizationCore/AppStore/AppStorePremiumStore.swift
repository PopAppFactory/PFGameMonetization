// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation
import UIKit

/// The store over StoreKit 2: the two products the configuration names, the account's verified
/// transactions, and the App Store's record of the first download.
///
/// `validate()` reads the entitlements, the record and the products in the background; the model
/// asks for it at start, at each return to the front, and on Play while access is not settled.
/// The store listens to `Transaction.updates` from the moment it is built. Its publishers send on
/// the main queue.
public final class AppStorePremiumStore: PremiumStoring, @unchecked Sendable {

  /// - Parameters:
  ///   - configuration: The product IDs and the rule for earlier buyers.
  ///   - earlierBuyerStore: Keeps the answer of the download's record once it holds for good,
  ///     which is then never read again.
  ///   - appTransactionReader: Reads the download's record.
  public convenience init(
    configuration: PremiumConfiguration,
    earlierBuyerStore: EarlierBuyerStoring,
    appTransactionReader: AppTransactionReading = LiveAppTransactionReader()
  ) {
    self.init(
      configuration: configuration,
      earlierBuyerStore: earlierBuyerStore,
      appTransactionReader: appTransactionReader,
      client: LiveStoreKitClient())
  }

  init(
    configuration: PremiumConfiguration,
    earlierBuyerStore: EarlierBuyerStoring,
    appTransactionReader: AppTransactionReading,
    client: StoreKitClient,
    now: @escaping @Sendable () -> Date = { Date() }
  ) {
    self.configuration = configuration
    self.earlierBuyerStore = earlierBuyerStore
    self.reader = appTransactionReader
    self.client = client
    self.now = now
    let updates = client.updates()
    updatesTask = Task { @MainActor [weak self] in
      for await transaction in updates {
        await self?.take(transaction)
      }
    }
  }

  deinit {
    updatesTask?.cancel()
  }

  // MARK: - PremiumStoring

  public var ownership: AnyPublisher<PremiumOwnership?, Never> { ownershipSubject.eraseToAnyPublisher() }
  public var record: AnyPublisher<DownloadRecord, Never> { recordSubject.eraseToAnyPublisher() }
  public var prices: AnyPublisher<PremiumPrices?, Never> { pricesSubject.eraseToAnyPublisher() }

  public func validate() {
    Task { @MainActor [self] in
      guard !isValidating else { return }
      isValidating = true
      async let ownership: Void = readOwnership()
      async let record: Void = readRecord()
      async let products: Void = readProducts()
      _ = await (ownership, record, products)
      isValidating = false
    }
  }

  public func purchase(_ plan: PremiumPlan) -> AnyPublisher<PurchaseOutcome, Never> {
    Deferred {
      Future { [self] promise in
        let promise = Unchecked(promise)
        Task { @MainActor in
          promise.value(.success(await self.buy(plan)))
        }
      }
    }
    .eraseToAnyPublisher()
  }

  public func restore() -> AnyPublisher<Void, Never> {
    Deferred {
      Future { [self] promise in
        let promise = Unchecked(promise)
        Task { @MainActor in
          try? await self.client.sync()
          await self.readOwnership()
          promise.value(.success(()))
        }
      }
    }
    .eraseToAnyPublisher()
  }

  public func manageSubscriptions(in scene: UIWindowScene) {
    Task { @MainActor [client] in
      await client.showManageSubscriptions(in: scene)
    }
  }

  // MARK: - Rules

  /// What the account owns, from its verified transactions.
  static func ownership(
    entitlements: [StoreEntitlement],
    latestMonthly: StoreEntitlement?,
    configuration: PremiumConfiguration,
    now: Date
  ) -> PremiumOwnership {
    let held = entitlements.filter { !$0.revoked }
    let lifetime = [configuration.lifetimeProductID].compactMap { $0 } + configuration.earlierProductIDs
    if held.contains(where: { lifetime.contains($0.productID) }) {
      return .lifetime
    }
    if let monthly = configuration.monthlyProductID,
       held.contains(where: { $0.productID == monthly && ($0.expirationDate ?? .distantFuture) > now }) {
      return .subscribed
    }
    return latestMonthly == nil ? .nothing : .lapsed
  }

  /// What the download's record says, from what `AppTransaction.shared` answered.
  static func record(for answer: AppTransactionAnswer, rule: EarlierBuyerRule) -> DownloadRecord {
    switch answer {
    case let .verified(.production, download):
      rule.isEarlierBuyer(download) ? .earlierBuyer : .notEarlierBuyer
    case .verified:
      .notEarlierBuyer
    case .networkError:
      .offline
    case .unverified:
      .unverified
    }
  }

  /// Whether what the record says holds for good, so the device keeps it: a verified download in
  /// production, under a rule the app has set. TestFlight shares the App Store build's Keychain, so
  /// an answer kept from it would lock a tester out of what they bought.
  static func holdsForGood(_ answer: AppTransactionAnswer, rule: EarlierBuyerRule) -> Bool {
    guard case .verified(.production, _) = answer else { return false }
    return rule.isSet
  }

  // MARK: - Private

  private let configuration: PremiumConfiguration
  private let earlierBuyerStore: EarlierBuyerStoring
  private let reader: AppTransactionReading
  private let client: StoreKitClient
  private let now: @Sendable () -> Date
  private let ownershipSubject = CurrentValueSubject<PremiumOwnership?, Never>(nil)
  private let recordSubject = CurrentValueSubject<DownloadRecord, Never>(.notRead)
  private let pricesSubject = CurrentValueSubject<PremiumPrices?, Never>(nil)
  private var updatesTask: Task<Void, Never>?
  @MainActor private var isValidating = false
  /// The transactions StoreKit has delivered since the app started, refunded products left out.
  @MainActor private var delivered: [StoreEntitlement] = []

  /// Keeps a transaction that a purchase or an update delivered, then reads the ownership with it:
  /// `Transaction.currentEntitlements` can trail the purchase that changed it.
  @MainActor private func take(_ transaction: StoreEntitlement) async {
    if transaction.revoked {
      delivered.removeAll { $0.productID == transaction.productID }
    } else {
      delivered.append(transaction)
    }
    await readOwnership()
  }

  @MainActor private func readOwnership() async {
    let entitlements = await client.entitlements()
    var latestMonthly: StoreEntitlement?
    if let monthly = configuration.monthlyProductID {
      latestMonthly = await client.latestTransaction(for: monthly)
    }
    ownershipSubject.send(Self.ownership(
      entitlements: entitlements + delivered,
      latestMonthly: latestMonthly,
      configuration: configuration,
      now: now()))
  }

  @MainActor private func readRecord() async {
    if let stored = earlierBuyerStore.isEarlierBuyer {
      recordSubject.send(stored ? .earlierBuyer : .notEarlierBuyer)
      return
    }
    let rule = configuration.earlierBuyerRule
    let answer = await reader.read()
    let record = Self.record(for: answer, rule: rule)
    if Self.holdsForGood(answer, rule: rule) {
      earlierBuyerStore.setEarlierBuyer(record == .earlierBuyer)
    }
    recordSubject.send(record)
  }

  @MainActor private func readProducts() async {
    let ids = [configuration.monthlyProductID, configuration.lifetimeProductID].compactMap { $0 }
    guard !ids.isEmpty, let products = try? await client.products(for: ids), !products.isEmpty else { return }
    let monthly = products.first { $0.id == configuration.monthlyProductID }
    let lifetime = products.first { $0.id == configuration.lifetimeProductID }
    pricesSubject.send(PremiumPrices(
      monthly: monthly?.displayPrice,
      lifetime: lifetime?.displayPrice,
      monthlyOfferOpen: monthly?.introductoryOfferOpen ?? (monthly == nil ? nil : false)))
  }

  @MainActor private func buy(_ plan: PremiumPlan) async -> PurchaseOutcome {
    guard let id = configuration.productID(for: plan) else { return .failed }
    switch await client.purchase(id) {
    case let .verified(transaction):
      await take(transaction)
      return .purchased
    case .unverified, .failed:
      return .failed
    case .pending:
      return .pending
    case .cancelled:
      return .cancelled
    }
  }
}

/// Carries a value the compiler cannot check into a task that runs on the main actor.
struct Unchecked<Value>: @unchecked Sendable {
  let value: Value
  init(_ value: Value) { self.value = value }
}
