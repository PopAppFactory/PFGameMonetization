// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine

/// Carries out what the prompt policy answers, for each screen that asks it: a card, the wait until
/// access settles and then the same question again, or the screen's own next step.
///
/// A screen keeps one, asks it, and takes no touch of its own while `isWaiting`:
///
///     prompter.ask({ policy.playPressed(access: $0) }, actions: actions)
public final class PremiumPrompter {

  /// What the screen does for each answer.
  public struct Actions {
    /// Cover the screen, usually with `PremiumWaitNode`.
    public var showWait: () -> Void
    public var hideWait: () -> Void
    /// Open the flow on this card.
    public var openCard: (PremiumFlowEntry) -> Void
    /// The policy asked for nothing: the screen goes on.
    public var proceed: () -> Void

    public init(
      showWait: @escaping () -> Void,
      hideWait: @escaping () -> Void,
      openCard: @escaping (PremiumFlowEntry) -> Void,
      proceed: @escaping () -> Void = {}
    ) {
      self.showWait = showWait
      self.hideWait = hideWait
      self.openCard = openCard
      self.proceed = proceed
    }
  }

  public init(access: PremiumAccessing) {
    self.access = access
  }

  /// Whether the wait is up.
  public private(set) var isWaiting = false

  /// Asks `question` about the access now and carries out its answer; on a wait, asks it again with
  /// the settled access. Does nothing while a wait is up.
  public func ask(_ question: @escaping (PremiumAccess) -> PremiumPrompt?, actions: Actions) {
    guard !isWaiting else { return }
    carryOut(question(access.currentAccess), question: question, actions: actions)
  }

  /// Drops a wait under way without hiding it: the screen is going.
  public func cancel() {
    waiting = nil
    isWaiting = false
  }

  // MARK: - Private

  private let access: PremiumAccessing
  private var waiting: AnyCancellable?

  private func carryOut(
    _ prompt: PremiumPrompt?, question: @escaping (PremiumAccess) -> PremiumPrompt?, actions: Actions
  ) {
    switch prompt {
    case .wait:
      isWaiting = true
      actions.showWait()
      waiting = access.settledAccess()
        .first()
        .sink { [weak self] settled in
          guard let self else { return }
          self.isWaiting = false
          self.waiting = nil
          actions.hideWait()
          self.carryOut(question(settled), question: question, actions: actions)
        }
    case let .card(entry):
      actions.openCard(entry)
    case nil:
      actions.proceed()
    }
  }
}
