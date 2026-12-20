// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation
import UIKit

/// Applies `PremiumAccess.rule` to what the store, the device and the clock say.
///
/// The model asks the store to validate when it starts, at each return to the front, and through
/// `revalidate()`. It ends the free week on time while the app is open.
/// `PremiumAccessWorker` starts and stops it in a CombineRIBs app.
public final class PremiumAccessModel: PremiumAccessing {

  /// The free week's length: seven days.
  public static let trialLength: TimeInterval = 7 * 24 * 60 * 60

  /// How long `settledAccess()` waits before it answers `.offline`.
  public static let settleLimit: TimeInterval = 10

  /// - Parameters:
  ///   - store: What the account owns, the download's record and the prices.
  ///   - trialStore: Keeps the free week's end.
  ///   - promptStore: Keeps whether the start card has closed, for `makePromptPolicy()`.
  ///   - clock: Ends the free week on time, and bounds `settledAccess(limit:)`.
  ///   - now: The time the free week is measured against.
  ///   - becameActive: Sends each time the app returns to the front.
  ///   - trialLength: The free week's length; another length is for tests and the pilot.
  public init(
    store: PremiumStoring,
    trialStore: TrialStoring,
    promptStore: PremiumPromptStoring,
    clock: PremiumClock,
    now: @escaping () -> Date = Date.init,
    becameActive: AnyPublisher<Void, Never>,
    trialLength: TimeInterval = PremiumAccessModel.trialLength
  ) {
    self.store = store
    self.trialStore = trialStore
    self.promptStore = promptStore
    self.clock = clock
    self.now = now
    self.becameActive = becameActive
    self.trialLength = trialLength
  }

  /// Validates, and follows the store, the free week and the app's returns to the front.
  public func start() {
    guard subscriptions.isEmpty else { return }
    trialEndSubject.send(trialStore.trialEnd)

    Publishers.CombineLatest4(store.ownership, store.record, trialEndSubject, checks.prepend(()))
      .sink { [weak self] ownership, record, trialEnd, _ in
        self?.update(ownership: ownership, record: record, trialEnd: trialEnd)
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
    weekTimer = nil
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

  public func startTrial() {
    guard trialStore.trialEnd == nil else { return }
    let end = now().addingTimeInterval(trialLength)
    trialStore.setTrialEnd(end)
    trialEndSubject.send(end)
  }

  public func purchase(_ plan: PremiumPlan) -> AnyPublisher<PurchaseOutcome, Never> {
    store.purchase(plan)
  }

  public func restore() -> AnyPublisher<Void, Never> {
    store.restore()
  }

  public func revalidate() {
    store.validate()
    checks.send(())
  }

  public func manageSubscriptions(in scene: UIWindowScene) {
    store.manageSubscriptions(in: scene)
  }

  // MARK: - Private

  private let store: PremiumStoring
  private let trialStore: TrialStoring
  private let promptStore: PremiumPromptStoring
  private let clock: PremiumClock
  private let now: () -> Date
  private let becameActive: AnyPublisher<Void, Never>
  private let trialLength: TimeInterval
  private let accessSubject = CurrentValueSubject<PremiumAccess, Never>(.checking)
  private let pricesSubject = CurrentValueSubject<PremiumPrices?, Never>(nil)
  private let trialEndSubject = CurrentValueSubject<Date?, Never>(nil)
  private let checks = PassthroughSubject<Void, Never>()
  private var subscriptions = Set<AnyCancellable>()
  private var weekTimer: AnyCancellable?

  private func update(ownership: PremiumOwnership?, record: DownloadRecord, trialEnd: Date?) {
    let access = PremiumAccess.rule(ownership: ownership, record: record, trialEnd: trialEnd, now: now())
    weekTimer = nil
    if case let .trial(end) = access {
      // A timer that fires early finds the week running, and sets the next one.
      weekTimer = clock.schedule(after: end.timeIntervalSince(now())) { [weak self] in
        self?.checks.send(())
      }
    }
    accessSubject.send(access)
  }
}
