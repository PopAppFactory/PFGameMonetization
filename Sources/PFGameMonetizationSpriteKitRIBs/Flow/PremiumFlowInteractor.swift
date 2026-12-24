// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import Foundation
import ModaalAppServices
import ModaalSupport
import UIKit

/// What the flow tells its parent.
public protocol PremiumFlowListener: AnyObject {
  /// The flow's last card has slid away: detach the flow.
  func premiumFlowDidClose()
}

/// What the flow's interactor drives: the card kit's `PremiumFlowNode`, or an app's own nodes.
public protocol PremiumFlowPresentable: Presentable {
  /// A button, a link or the close icon of the card that is up.
  var actionHandler: AnyActionHandler<PremiumCardAction>? { get set }
  /// The card slides up, in place of any card that is up.
  func show(_ card: PremiumCard)
  /// The card that is up takes new texts in place, and keeps its busy state.
  func update(_ card: PremiumCard)
  /// The card that is up slides down, then `completion`; at once if none is up.
  func hideCard(completion: @escaping () -> Void)
  /// The card's controls wait, dimmed, or come back.
  func setBusy(_ busy: Bool)
}

/// Runs the flow on a `PremiumFlowRunner`: it sends the runner the card's actions and the gate's
/// answers, and carries out what the runner asks of the cards, the gate and the app.
final class PremiumFlowInteractor: PresentableInteractor<PremiumFlowPresentable>, PremiumFlowInteractable {

  weak var router: PremiumFlowRouting?
  weak var listener: PremiumFlowListener?

  init(
    presenter: PremiumFlowPresentable,
    runner: PremiumFlowRunner,
    skin: PremiumSkin,
    urlOpener: URLOpening,
    windowScene: @escaping () -> UIWindowScene?
  ) {
    self.runner = runner
    self.skin = skin
    self.urlOpener = urlOpener
    self.findWindowScene = windowScene
    super.init(presenter: presenter)
    runner.output = self
    presenter.actionHandler = AnyActionHandler(self) { interactor, action in
      interactor.runner.send(.action(action))
    }
  }

  override func didBecomeActive() {
    super.didBecomeActive()
    skin.prepare()
    runner.start()
  }

  override func willResignActive() {
    super.willResignActive()
    runner.stop()
    skin.release()
  }

  // MARK: - PremiumGateListener

  func premiumGateDidPass() {
    runner.send(.gatePassed)
  }

  func premiumGateDidFail() {
    runner.send(.gateFailed)
  }

  func premiumGateDidClose() {
    runner.send(.gateClosed)
  }

  // MARK: - Private

  private let runner: PremiumFlowRunner
  private let skin: PremiumSkin
  private let urlOpener: URLOpening
  private let findWindowScene: () -> UIWindowScene?
}

// MARK: - PremiumFlowOutput

extension PremiumFlowInteractor: PremiumFlowOutput {

  func showCard(_ card: PremiumCard) {
    presenter.show(card)
  }

  func updateCard(_ card: PremiumCard) {
    presenter.update(card)
  }

  func hideCard(completion: @escaping () -> Void) {
    presenter.hideCard(completion: completion)
  }

  func setBusy(_ busy: Bool) {
    presenter.setBusy(busy)
  }

  func showGate() {
    router?.routeToGate()
  }

  func hideGate() {
    router?.dismissGate()
  }

  func playButtonSound() {
    skin.playButtonSound()
  }

  func openURL(_ url: URL) {
    urlOpener.open(url)
  }

  var windowScene: UIWindowScene? { findWindowScene() }

  func flowDidClose() {
    listener?.premiumFlowDidClose()
  }
}
