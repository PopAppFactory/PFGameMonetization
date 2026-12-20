// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import Combine
import CombineSchedulers
import Foundation
import UIKit

/// A store with no App Store behind it, for DEBUG builds: the pilot's launch arguments and the
/// end-to-end tests run on it.
///
/// By default it owns nothing, reads the download's record as `.notEarlierBuyer`, shows $1.99 a
/// month and $12.99 for life in the device's locale, opens the monthly free week, and lands a
/// purchase 0.5 s after it is asked. `Answers` changes each of these.
public final class SimulatedPremiumStore: PremiumStoring {

  /// What the store answers.
  public struct Answers: Equatable, Sendable {
    /// How every purchase ends.
    public var outcome: PurchaseOutcome
    public var record: DownloadRecord
    public var ownership: PremiumOwnership
    /// Whether the monthly free week is open to the account.
    public var monthlyOfferOpen: Bool
    /// How long the first answers are held back. `.infinity` never answers.
    public var delay: TimeInterval

    public init(
      outcome: PurchaseOutcome = .purchased,
      record: DownloadRecord = .notEarlierBuyer,
      ownership: PremiumOwnership = .nothing,
      monthlyOfferOpen: Bool = true,
      delay: TimeInterval = 0
    ) {
      self.outcome = outcome
      self.record = record
      self.ownership = ownership
      self.monthlyOfferOpen = monthlyOfferOpen
      self.delay = delay
    }
  }

  /// The time between a purchase or a restore and its answer.
  public static let answerDelay: TimeInterval = 0.5

  /// Called when Manage subscription is asked for, since no sheet is shown.
  public var onManageSubscriptions: (() -> Void)?

  public init(
    answers: Answers = Answers(),
    scheduler: AnySchedulerOf<DispatchQueue> = .main,
    locale: Locale = .current
  ) {
    self.answers = answers
    self.scheduler = scheduler
    self.locale = locale
    if answers.delay == 0 {
      answer()
    } else if answers.delay.isFinite {
      pendingAnswer = Just(())
        .delay(for: .seconds(answers.delay), scheduler: scheduler)
        .sink { [weak self] in self?.answer() }
    }
  }

  // MARK: - PremiumStoring

  public var ownership: AnyPublisher<PremiumOwnership?, Never> { ownershipSubject.eraseToAnyPublisher() }
  public var record: AnyPublisher<DownloadRecord, Never> { recordSubject.eraseToAnyPublisher() }
  public var prices: AnyPublisher<PremiumPrices?, Never> { pricesSubject.eraseToAnyPublisher() }

  public func validate() {}

  public func purchase(_ plan: PremiumPlan) -> AnyPublisher<PurchaseOutcome, Never> {
    let outcome = answers.outcome
    return Just(outcome)
      .delay(for: .seconds(Self.answerDelay), scheduler: scheduler)
      .handleEvents(receiveOutput: { [weak self] outcome in
        guard outcome == .purchased else { return }
        self?.ownershipSubject.send(plan == .monthly ? .subscribed : .lifetime)
      })
      .eraseToAnyPublisher()
  }

  public func restore() -> AnyPublisher<Void, Never> {
    Just(())
      .delay(for: .seconds(Self.answerDelay), scheduler: scheduler)
      .eraseToAnyPublisher()
  }

  public func manageSubscriptions(in scene: UIWindowScene) {
    onManageSubscriptions?()
  }

  // MARK: - Private

  private let answers: Answers
  private let scheduler: AnySchedulerOf<DispatchQueue>
  private let locale: Locale
  private let ownershipSubject = CurrentValueSubject<PremiumOwnership?, Never>(nil)
  private let recordSubject = CurrentValueSubject<DownloadRecord, Never>(.notRead)
  private let pricesSubject = CurrentValueSubject<PremiumPrices?, Never>(nil)
  private var pendingAnswer: AnyCancellable?

  private func answer() {
    pendingAnswer = nil
    pricesSubject.send(PremiumPrices(
      monthly: price(1.99),
      lifetime: price(12.99),
      monthlyOfferOpen: answers.monthlyOfferOpen))
    recordSubject.send(answers.record)
    ownershipSubject.send(answers.ownership)
  }

  private func price(_ amount: Double) -> String? {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.locale = locale
    formatter.currencyCode = "USD"
    return formatter.string(from: NSNumber(value: amount))
  }
}
#endif
