// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import Foundation

/// Reads the launch arguments that set Premium's answers in a DEBUG build, for screenshots and
/// for end-to-end tests.
///
/// - `-PilotPremium checking|offline|unverified|notStarted|ended|subscribed|lifetime` forces the
///   access, with the start card's record kept in memory;
/// - `-PilotPurchase pending|cancelled|failed` ends every simulated purchase that way;
/// - `-PilotReset` deletes the package's Keychain items and `UserDefaults` key at launch;
/// - `-PilotRecord earlierBuyer|notEarlierBuyer|offline|unverified` sets the download's record;
/// - `-PilotOwns nothing|lapsed|subscribed|lifetime` sets what the account owns;
/// - `-PilotAnswerAfter <seconds>` holds the store's first answers back;
/// - `-PilotLapseAfter <seconds>` lapses the subscription that long after it starts, as a free week
///   the parent has cancelled does;
/// - `-PilotOffer used` says the account has had the monthly product's free week;
/// - `-PilotPopup trialStart|trialEnded|premium|pending|offline|wait` opens a card, or the wait, on
///   the menu at once, for screenshots; an app's own values of it are left to the app;
/// - `-PilotGate pass|fail` answers each parents' gate the flow raises, a second after it comes up;
/// - `-PilotShowAccess` names the access in a corner of the screen, as `premium.access`.
public struct PremiumPilot: Equatable {

  /// The access `-PilotPremium` forces.
  public enum ForcedAccess: String, CaseIterable, Sendable {
    case checking, offline, unverified, notStarted, ended, subscribed, lifetime
  }

  /// What `-PilotGate` answers.
  public enum GateAnswer: String, CaseIterable, Sendable {
    case pass, fail
  }

  public var forcedAccess: ForcedAccess?
  public var purchaseOutcome: PurchaseOutcome?
  public var resetsDevice: Bool
  public var record: DownloadRecord?
  public var ownership: PremiumOwnership?
  public var answerAfter: TimeInterval?
  public var lapseAfter: TimeInterval?
  public var offerUsed: Bool
  /// What `-PilotPopup` opens.
  public var popup: PremiumPrompt?
  /// `PremiumFlowRunner` gives this answer to the gates it raises. An app reads it for a gate of its
  /// own, such as the one in front of its settings.
  public var gateAnswer: GateAnswer?
  public var showsAccess: Bool

  public init(arguments: [String] = ProcessInfo.processInfo.arguments) {
    func value(_ name: String) -> String? {
      guard let index = arguments.firstIndex(of: name), arguments.indices.contains(index + 1) else { return nil }
      return arguments[index + 1]
    }
    forcedAccess = value("-PilotPremium").flatMap(ForcedAccess.init(rawValue:))
    purchaseOutcome = value("-PilotPurchase").flatMap(Self.outcome(_:))
    resetsDevice = arguments.contains("-PilotReset")
    record = value("-PilotRecord").flatMap(Self.record(_:))
    ownership = value("-PilotOwns").flatMap(Self.ownership(_:))
    answerAfter = value("-PilotAnswerAfter").flatMap(TimeInterval.init)
    lapseAfter = value("-PilotLapseAfter").flatMap(TimeInterval.init)
    offerUsed = value("-PilotOffer") == "used"
    popup = value("-PilotPopup").flatMap(Self.popup(_:))
    gateAnswer = value("-PilotGate").flatMap(GateAnswer.init(rawValue:))
    showsAccess = arguments.contains("-PilotShowAccess")
  }

  /// Whether an argument sets the store's answers, so the app builds `SimulatedPremiumStore`.
  public var simulatesStore: Bool {
    forcedAccess != nil || purchaseOutcome != nil || record != nil || ownership != nil
      || answerAfter != nil || lapseAfter != nil || offerUsed || popup != nil
  }

  /// The simulated store's answers.
  public var storeAnswers: SimulatedPremiumStore.Answers {
    var answers = SimulatedPremiumStore.Answers()
    switch forcedAccess {
    case .checking: answers.delay = .infinity
    case .offline: answers.record = .offline
    case .unverified: answers.record = .unverified
    case .subscribed: answers.ownership = .subscribed
    case .lifetime: answers.ownership = .lifetime
    case .ended: answers.ownership = .lapsed
    case .notStarted, nil: break
    }
    if let purchaseOutcome { answers.outcome = purchaseOutcome }
    if let record { answers.record = record }
    if let ownership { answers.ownership = ownership }
    if let answerAfter { answers.delay = answerAfter }
    answers.lapseAfter = lapseAfter
    answers.monthlyOfferOpen = !offerUsed
    return answers
  }

  /// The in-memory store that stands in for the device's under `-PilotPremium`; `nil` without the
  /// argument.
  public func forcedDeviceStore() -> InMemoryPremiumStore? {
    forcedAccess.map { _ in InMemoryPremiumStore() }
  }

  /// Under `-PilotReset`, deletes what the package keeps on the device.
  public func resetDeviceIfAsked(keychain: KeychainPremiumStore, prompts: UserDefaultsPromptStore) {
    guard resetsDevice else { return }
    keychain.removeAll()
    prompts.removeAll()
  }

  // MARK: - Private

  private static func popup(_ text: String) -> PremiumPrompt? {
    switch text {
    case "trialStart": .card(.start)
    case "trialEnded": .card(.ended)
    case "premium": .card(.premium)
    case "pending": .card(.pending)
    case "offline": .card(.offline)
    case "wait": .wait
    default: nil
    }
  }

  private static func outcome(_ text: String) -> PurchaseOutcome? {
    switch text {
    case "purchased": .purchased
    case "pending": .pending
    case "cancelled": .cancelled
    case "failed": .failed
    default: nil
    }
  }

  private static func record(_ text: String) -> DownloadRecord? {
    switch text {
    case "earlierBuyer": .earlierBuyer
    case "notEarlierBuyer": .notEarlierBuyer
    case "offline": .offline
    case "unverified": .unverified
    default: nil
    }
  }

  private static func ownership(_ text: String) -> PremiumOwnership? {
    switch text {
    case "nothing": .nothing
    case "lapsed": .lapsed
    case "subscribed": .subscribed
    case "lifetime": .lifetime
    default: nil
    }
  }
}
#endif
