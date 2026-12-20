// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineRIBs
import Foundation
import ModaalSpriteKitRIBs
import PFGameMonetizationSpriteKitRIBs

protocol GameRouting: SceneRouting {
  func routeToFlow(_ entry: PremiumFlowEntry)
  func dismissFlow()
  var isShowingFlow: Bool { get }
}

protocol GameListener: AnyObject {
  func gameWantsMenu()
}

protocol GamePresentable: Presentable {
  var handler: GamePresentableListener? { get set }
  func show(level: GameLevel, round: GameRound, locked: Bool)
  func showWait()
  func hideWait()
}

protocol GamePresentableListener: AnyObject {
  func tileTapped(_ number: Int)
  func levelTapped(_ level: GameLevel)
  func backTapped()
}

/// The game: a round of numbered tiles on each level. The Premium level's round takes no touch
/// while access is not playable: a touch asks the prompt policy, as Play does, and opens its card.
final class GameInteractor: PresentableInteractor<GamePresentable>, GameInteractable, GamePresentableListener {

  /// How long a finished round stays before the next.
  static let nextRoundDelay: TimeInterval = 1.5

  weak var router: GameRouting?
  weak var listener: GameListener?

  private(set) var level = GameLevel.free
  private(set) var round = GameRound()

  init(presenter: GamePresentable, access: PremiumAccessing, policy: PremiumPromptPolicy, clock: PremiumClock) {
    self.access = access
    self.policy = policy
    self.clock = clock
    runner = PremiumPromptRunner(access: access)
    super.init(presenter: presenter)
    presenter.handler = self
  }

  override func didBecomeActive() {
    super.didBecomeActive()
    access.access
      .map(\.isPlayable)
      .removeDuplicates()
      .sink { [weak self] _ in self?.show() }
      .cancelOnDeactivate(interactor: self)
  }

  override func willResignActive() {
    super.willResignActive()
    nextRound = nil
    runner.cancel()
  }

  // MARK: - GamePresentableListener

  func tileTapped(_ number: Int) {
    guard !runner.isWaiting, router?.isShowingFlow != true else { return }
    guard isPlayable else {
      let policy = policy
      runner.run(
        policy.playPressed(access: access.currentAccess),
        question: { policy.playPressed(access: $0) },
        actions: PremiumPromptRunner.Actions(
          showWait: { [weak self] in self?.presenter.showWait() },
          hideWait: { [weak self] in self?.presenter.hideWait() },
          openFlow: { [weak self] in self?.router?.routeToFlow($0) },
          proceed: {}))
      return
    }
    guard round.tap(number) else { return }
    show()
    if round.isFinished {
      nextRound = clock.schedule(after: Self.nextRoundDelay) { [weak self] in
        guard let self else { return }
        self.round = GameRound()
        self.show()
      }
    }
  }

  func levelTapped(_ level: GameLevel) {
    guard level != self.level else { return }
    self.level = level
    round = GameRound()
    nextRound = nil
    show()
  }

  func backTapped() {
    listener?.gameWantsMenu()
  }

  // MARK: - PremiumFlowListener

  func premiumFlowDidClose() {
    router?.dismissFlow()
  }

  // MARK: - Private

  private let access: PremiumAccessing
  private let policy: PremiumPromptPolicy
  private let clock: PremiumClock
  private let runner: PremiumPromptRunner
  private var nextRound: AnyCancellable?

  /// The free level always plays; the Premium level while access is playable.
  private var isPlayable: Bool {
    level == .free || access.currentAccess.isPlayable
  }

  private func show() {
    presenter.show(level: level, round: round, locked: !isPlayable)
  }
}
