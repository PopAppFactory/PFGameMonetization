// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import PFGameMonetizationSpriteKitRIBs

/// Runs what the prompt policy answers, as each screen that asks it must: the wait until access
/// settles and then the same question again, the flow on a card, or the screen's own next step.
final class PremiumPromptRunner {

  struct Actions {
    var showWait: () -> Void
    var hideWait: () -> Void
    var openFlow: (PremiumFlowEntry) -> Void
    /// The policy asked for nothing: the screen goes on.
    var proceed: () -> Void
  }

  init(access: PremiumAccessing) {
    self.access = access
  }

  /// Whether the wait is up.
  private(set) var isWaiting = false

  /// Runs `prompt`; on a wait, asks `question` again with the settled access.
  func run(_ prompt: PremiumPrompt?, question: @escaping (PremiumAccess) -> PremiumPrompt?, actions: Actions) {
    switch prompt {
    case .wait:
      isWaiting = true
      actions.showWait()
      waiting = access.settledAccess()
        .sink { [weak self] settled in
          guard let self else { return }
          self.isWaiting = false
          self.waiting = nil
          actions.hideWait()
          self.run(question(settled), question: question, actions: actions)
        }
    case let .card(entry):
      actions.openFlow(entry)
    case nil:
      actions.proceed()
    }
  }

  /// Drops a wait under way.
  func cancel() {
    waiting = nil
    isWaiting = false
  }

  // MARK: - Private

  private let access: PremiumAccessing
  private var waiting: AnyCancellable?
}
