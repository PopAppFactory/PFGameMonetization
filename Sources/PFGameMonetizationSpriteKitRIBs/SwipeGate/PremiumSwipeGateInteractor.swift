// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineRIBs
import Foundation
import ModaalSupport
import UIKit

/// What the swipe gate's interactor drives.
protocol PremiumSwipeGatePresentable: Presentable {
  /// The swipe the gate asks for, or any other.
  var swiped: AnyActionHandler<PremiumSwipeShield.Swipe.Answer>? { get set }
  /// A first finger is on the gate, or the system has taken the last one away.
  var touched: AnyActionHandler<Bool>? { get set }
  /// The close icon, or VoiceOver's escape gesture.
  var closed: AnyActionHandler<Void>? { get set }

  /// Takes no more touches and slides out, then calls back.
  func leave(completion: @escaping () -> Void)
}

/// Waits for the swipe, and gives up after five seconds without a finger on the gate. While
/// VoiceOver, Switch Control or AssistiveTouch is on, it waits as long as it takes.
///
/// It tells the flow once, after its card has gone: the flow takes it away at once.
final class PremiumSwipeGateInteractor: PresentableInteractor<PremiumSwipeGatePresentable> {

  /// How long the gate waits without a finger on it.
  static let timeout: TimeInterval = 5

  weak var listener: PremiumGateListener?

  /// - Parameter isAssisted: Whether the gate has no time limit; asked when the time is up. iOS does
  ///   not tell an app about Voice Control.
  init(
    presenter: PremiumSwipeGatePresentable, clock: PremiumClock, skin: PremiumSkin,
    isAssisted: @escaping () -> Bool = {
      onMain {
        UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning
          || UIAccessibility.isAssistiveTouchRunning
      }
    }
  ) {
    self.clock = clock
    self.skin = skin
    self.isAssisted = isAssisted
    super.init(presenter: presenter)

    presenter.swiped = AnyActionHandler(self) { $0.swipeEnded($1) }
    presenter.touched = AnyActionHandler(self) { gate, isTouched in
      isTouched ? gate.timer = nil : gate.startTimer(after: Self.timeout)
    }
    presenter.closed = AnyActionHandler(self) { $0.finish { $0.premiumGateDidClose() } }
  }

  override func didBecomeActive() {
    super.didBecomeActive()
    startTimer(after: PremiumPopoverHost.slideDuration + Self.timeout)
  }

  override func willResignActive() {
    super.willResignActive()
    timer = nil
  }

  // MARK: - Private

  private let clock: PremiumClock
  private let skin: PremiumSkin
  private let isAssisted: () -> Bool
  private var timer: AnyCancellable?
  private var isFinished = false

  private func startTimer(after delay: TimeInterval) {
    guard !isFinished else { return }
    timer = clock.schedule(after: delay) { [weak self] in
      guard let self, !self.isAssisted() else { return }
      self.finish { $0.premiumGateDidClose() }
    }
  }

  private func swipeEnded(_ answer: PremiumSwipeShield.Swipe.Answer) {
    switch answer {
    case .passed:
      if !isFinished { skin.playButtonSound() }
      finish { $0.premiumGateDidPass() }
    case .failed:
      finish { $0.premiumGateDidFail() }
    }
  }

  private func finish(_ tell: @escaping (PremiumGateListener) -> Void) {
    guard !isFinished else { return }
    isFinished = true
    timer = nil
    presenter.leave { [weak self] in
      guard let listener = self?.listener else { return }
      tell(listener)
    }
  }
}
