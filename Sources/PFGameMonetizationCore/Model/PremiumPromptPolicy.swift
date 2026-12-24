// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

/// Decides which card, if any, the menu's appearance and the player's Play call for.
///
/// The app builds one at each launch: it keeps in memory whether it has shown the ended card in
/// this launch. The app keeps the timing, 1 s after its menu appears, and the guards for its
/// other popups.
public final class PremiumPromptPolicy {

  /// - Parameters:
  ///   - promptStore: Keeps whether the start card has closed on this install.
  ///   - revalidate: Asks the store to validate again; Play calls it while access is
  ///     `.checking`, `.offline` or `.unverified`.
  public init(promptStore: PremiumPromptStoring, revalidate: @escaping () -> Void = {}) {
    self.promptStore = promptStore
    self.revalidate = revalidate
  }

  /// What the menu's appearance calls for.
  ///
  /// Ask only when the menu can open a card: the ended card counts as shown once this answers it.
  ///
  /// - `.card(.ended)` while access is `.ended`, unless this launch has shown it, here or on Play;
  /// - on a first launch, until the start card has closed on this install: `.wait` while
  ///   `.checking`, and `.card(.start)` while `.offline`, `.unverified` or `.notStarted`.
  ///   When the answer opens play, the start card counts as closed;
  /// - `nil` otherwise. A `nil` while `.checking` counts nothing: ask again when access changes
  ///   while the menu is up.
  public func menuAppeared(access: PremiumAccess) -> PremiumPrompt? {
    if access == .ended {
      guard !endedShown else { return nil }
      endedShown = true
      return .card(.ended)
    }
    guard !promptStore.startCardClosed else { return nil }
    switch access {
    case .checking:
      return .wait
    case .offline, .unverified, .notStarted:
      return .card(.start)
    case .trial, .subscribed, .lifetime:
      promptStore.setStartCardClosed()
      return nil
    case .ended:
      return nil
    }
  }

  /// What the player's Play calls for; `nil` lets the game start. It answers `.card(.ended)` each
  /// time, and the menu then no longer brings that card up by itself.
  public func playPressed(access: PremiumAccess) -> PremiumPrompt? {
    switch access {
    case .trial, .subscribed, .lifetime:
      return nil
    case .checking:
      revalidate()
      return .wait
    case .offline:
      revalidate()
      return .card(.offline)
    case .unverified:
      revalidate()
      return .card(.start)
    case .notStarted:
      return .card(.start)
    case .ended:
      endedShown = true
      return .card(.ended)
    }
  }

  /// The start card has closed, by any path. The flow calls it.
  public func startCardClosed() {
    promptStore.setStartCardClosed()
  }

  private let promptStore: PremiumPromptStoring
  private let revalidate: () -> Void
  private var endedShown = false
}
