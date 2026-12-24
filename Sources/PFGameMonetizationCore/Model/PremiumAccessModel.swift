// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation
import UIKit

/// Applies `PremiumAccess.rule` to what the store says.
///
/// The model asks the store to validate when it starts, at each return to the front, and through
/// `revalidate()`.
/// `PremiumAccessWorker` starts and stops it in a CombineRIBs app.
public final class PremiumAccessModel: PremiumAccessing {

  /// How long `settledAccess()` waits before it answers `.offline`.
  public static let settleLimit: TimeInterval = 10

  /// - Parameters:
  ///   - store: What the account owns, the download's record and the prices.
  ///   - promptStore: Keeps whether the start card has closed, for `makePromptPolicy()`.
  ///   - clock: Bounds `settledAccess(limit:)`.
  ///   - becameActive: Sends each time the app returns to the front.
  public init(
    store: PremiumStoring,
    promptStore: PremiumPromptStoring,
    clock: PremiumClock,
    becameActive: AnyPublisher<Void, Never>
  ) {
    self.store = store
    self.promptStore = promptStore
    self.clock = clock
    self.becameActive = becameActive
  }

  /// Validates, and follows the store and the app's returns to the front.
  public func start() {
    guard subscriptions.isEmpty else { return }
    store.ownership
      .combineLatest(store.record)
      .sink { [weak self] ownership, record in
        self?.accessSubject.send(PremiumAccess.rule(ownership: ownership, record: record))
      }
      .store(in: &subscriptions)

    store.prices
      .sink { [weak self] in self?.pricesSubject.send($0) }
      .store(in: &subscriptions)

    becameActive
      .sink { [weak self] in self?.revalidate() }
      .store(in: &subscriptions)

    store.validate()
  }

  /// Stops following. The access keeps its last value.
  public func stop() {
    subscriptions.removeAll()
  }

  /// A policy for this launch, over the model's prompt store, which revalidates on Play.
  public func makePromptPolicy() -> PremiumPromptPolicy {
    PremiumPromptPolicy(promptStore: promptStore) { [weak self] in self?.revalidate() }
  }

  // MARK: - PremiumAccessing

  public var access: AnyPublisher<PremiumAccess, Never> {
    accessSubject.removeDuplicates().eraseToAnyPublisher()
  }

  public var currentAccess: PremiumAccess { accessSubject.value }

  public func settledAccess(limit: TimeInterval) -> AnyPublisher<PremiumAccess, Never> {
    let current = accessSubject.value
    if current != .checking {
      return Just(current).eraseToAnyPublisher()
    }
    let accessSubject = accessSubject
    let clock = clock
    return Deferred { () -> AnyPublisher<PremiumAccess, Never> in
      let limitPassed = PassthroughSubject<PremiumAccess, Never>()
      var timer: AnyCancellable?
      return accessSubject
        .filter { $0 != .checking }
        .merge(with: limitPassed)
        .first()
        .handleEvents(
          receiveSubscription: { _ in
            timer = clock.schedule(after: limit) { limitPassed.send(.offline) }
          },
          receiveCompletion: { _ in timer?.cancel() },
          receiveCancel: { timer?.cancel() })
        .eraseToAnyPublisher()
    }
    .eraseToAnyPublisher()
  }

  public var prices: AnyPublisher<PremiumPrices?, Never> { pricesSubject.eraseToAnyPublisher() }

  public var currentPrices: PremiumPrices? { pricesSubject.value }

  public func purchase(_ plan: PremiumPlan) -> AnyPublisher<PurchaseOutcome, Never> {
    store.purchase(plan)
  }

  public func restore() -> AnyPublisher<Void, Never> {
    store.restore()
  }

  public func revalidate() {
    store.validate()
  }

  public func manageSubscriptions(in scene: UIWindowScene) {
    store.manageSubscriptions(in: scene)
  }

  // MARK: - Private

  private let store: PremiumStoring
  private let promptStore: PremiumPromptStoring
  private let clock: PremiumClock
  private let becameActive: AnyPublisher<Void, Never>
  private let accessSubject = CurrentValueSubject<PremiumAccess, Never>(.checking)
  private let pricesSubject = CurrentValueSubject<PremiumPrices?, Never>(nil)
  private var subscriptions = Set<AnyCancellable>()
}
