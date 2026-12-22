// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import Foundation

/// Reads the launch arguments that set Premium's answers in a DEBUG build, for screenshots and
/// for end-to-end tests.
///
/// - `-PilotPremium checking|offline|unverified|notStarted|trial|ended|subscribed|lifetime` forces
///   the access, with the free week and the start card's record kept in memory;
/// - `-PilotPurchase pending|cancelled|failed` ends every simulated purchase that way;
/// - `-PilotReset` deletes the package's Keychain items and `UserDefaults` key at launch;
/// - `-PilotRecord earlierBuyer|notEarlierBuyer|offline|unverified` sets the download's record;
/// - `-PilotOwns nothing|lapsed|subscribed|lifetime` sets what the account owns;
/// - `-PilotAnswerAfter <seconds>` holds the store's first answers back;
/// - `-PilotWeek <seconds>` makes the free week that long;
/// - `-PilotOffer used` says the account has had the monthly product's free week;
/// - `-PilotPopup trialStart|trialEnded|premium|pending|offline|wait` opens a card, or the wait, on
///   the menu at once, for screenshots; an app's own values of it are left to the app;
/// - `-PilotUITest` asks the app to expose its named nodes to UI tests.
public struct PremiumPilot: Equatable {

  /// The access `-PilotPremium` forces.
  public enum ForcedAccess: String, CaseIterable, Sendable {
    case checking, offline, unverified, notStarted, trial, ended, subscribed, lifetime
  }

  public var forcedAccess: ForcedAccess?
  public var purchaseOutcome: PurchaseOutcome?
  public var resetsDevice: Bool
  public var record: DownloadRecord?
  public var ownership: PremiumOwnership?
  public var answerAfter: TimeInterval?
  public var trialLength: TimeInterval?
  public var offerUsed: Bool
  /// What `-PilotPopup` opens.
  public var popup: PremiumPrompt?
  public var exposesNodesToUITests: Bool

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
    trialLength = value("-PilotWeek").flatMap(TimeInterval.init)
    offerUsed = value("-PilotOffer") == "used"
    popup = value("-PilotPopup").flatMap(Self.popup(_:))
    exposesNodesToUITests = arguments.contains("-PilotUITest")
  }

  /// Whether an argument sets the store's answers, so the app builds `SimulatedPremiumStore`.
  public var simulatesStore: Bool {
    forcedAccess != nil || purchaseOutcome != nil || record != nil || ownership != nil
      || answerAfter != nil || offerUsed || popup != nil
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
    case .notStarted, .trial, .ended, nil: break
    }
    if let purchaseOutcome { answers.outcome = purchaseOutcome }
    if let record { answers.record = record }
    if let ownership { answers.ownership = ownership }
    if let answerAfter { answers.delay = answerAfter }
    answers.monthlyOfferOpen = !offerUsed
    return answers
  }

  /// The in-memory store that stands in for the device's under `-PilotPremium`, with the free week
  /// `trial` and `ended` need; `nil` without the argument.
  public func forcedDeviceStore(now: Date) -> InMemoryPremiumStore? {
    guard let forcedAccess else { return nil }
    switch forcedAccess {
    case .trial:
      return InMemoryPremiumStore(trialEnd: now.addingTimeInterval(trialLength ?? PremiumAccessModel.trialLength))
    case .ended:
      return InMemoryPremiumStore(trialEnd: now.addingTimeInterval(-1))
    default:
      return InMemoryPremiumStore()
    }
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
