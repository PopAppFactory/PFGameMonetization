// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineRIBs
import Foundation
import ModaalSpriteKitRIBs
import PFGameMonetizationSpriteKitRIBs

protocol MenuRouting: SceneRouting {
  func routeToFlow(_ entry: PremiumFlowEntry)
  func dismissFlow()
  func routeToSettings()
  func dismissSettings()
  var isShowingPopup: Bool { get }
}

protocol MenuListener: AnyObject {
  func menuWantsToPlay()
}

protocol MenuPresentable: Presentable {
  var handler: MenuPresentableListener? { get set }
  func showAccess(_ access: PremiumAccess)
  func showWait()
  func hideWait()
}

protocol MenuPresentableListener: AnyObject {
  func playTapped()
  func settingsTapped()
}

/// The menu: it asks the prompt policy 1 s after it appears and again when access changes while
/// it is up, asks it again on Play, and opens Settings. A card that Play opens leads into the game
/// once it closes, whatever the access: the first level is left free.
final class MenuInteractor: PresentableInteractor<MenuPresentable>, MenuInteractable, MenuPresentableListener {

  /// How long after the menu appears the policy is asked.
  static let appearanceDelay: TimeInterval = 1

  weak var router: MenuRouting?
  weak var listener: MenuListener?

  init(
    presenter: MenuPresentable,
    access: PremiumAccessing,
    policy: PremiumPromptPolicy,
    clock: PremiumClock,
    pilotPrompt: PremiumPrompt?
  ) {
    self.access = access
    self.policy = policy
    self.clock = clock
    self.pilotPrompt = pilotPrompt
    prompter = PremiumPrompter(access: access)
    super.init(presenter: presenter)
    presenter.handler = self
  }

  override func didBecomeActive() {
    super.didBecomeActive()
    access.access
      .removeDuplicates()
      .sink { [weak self] access in
        guard let self else { return }
        self.presenter.showAccess(access)
        if self.appeared { self.askOnAppearance() }
      }
      .cancelOnDeactivate(interactor: self)

    if let pilotPrompt {
      appeared = true
      switch pilotPrompt {
      case .wait: presenter.showWait()
      case let .card(entry): router?.routeToFlow(entry)
      }
      return
    }
    appearance = clock.schedule(after: Self.appearanceDelay) { [weak self] in
      self?.appeared = true
      self?.askOnAppearance()
    }
  }

  override func willResignActive() {
    super.willResignActive()
    appearance = nil
    prompter.cancel()
  }

  // MARK: - MenuPresentableListener

  func playTapped() {
    guard !isBusy else { return }
    let policy = policy
    var actions = actions(then: { [weak self] in self?.listener?.menuWantsToPlay() })
    let openCard = actions.openCard
    actions.openCard = { [weak self] entry in
      self?.playsAfterFlow = true
      openCard(entry)
    }
    prompter.ask({ policy.playPressed(access: $0) }, actions: actions)
  }

  func settingsTapped() {
    guard !isBusy else { return }
    router?.routeToSettings()
  }

  // MARK: - PremiumFlowListener

  func premiumFlowDidClose() {
    router?.dismissFlow()
    guard playsAfterFlow else { return }
    playsAfterFlow = false
    listener?.menuWantsToPlay()
  }

  // MARK: - SettingsListener

  func settingsDidClose() {
    router?.dismissSettings()
  }

  func settingsWantsManageSubscription() {
    router?.dismissSettings()
    router?.routeToFlow(.manageSubscription)
  }

  // MARK: - Private

  private let access: PremiumAccessing
  private let policy: PremiumPromptPolicy
  private let clock: PremiumClock
  private let pilotPrompt: PremiumPrompt?
  private let prompter: PremiumPrompter
  private var appearance: AnyCancellable?
  private var appeared = false
  /// Play opened the flow: the game opens when it closes.
  private var playsAfterFlow = false

  private var isBusy: Bool {
    prompter.isWaiting || router?.isShowingPopup == true
  }

  private func askOnAppearance() {
    guard !isBusy, pilotPrompt == nil else { return }
    let policy = policy
    prompter.ask({ policy.menuAppeared(access: $0) }, actions: actions(then: {}))
  }

  private func actions(then proceed: @escaping () -> Void) -> PremiumPrompter.Actions {
    PremiumPrompter.Actions(
      showWait: { [weak self] in self?.presenter.showWait() },
      hideWait: { [weak self] in self?.presenter.hideWait() },
      openCard: { [weak self] in self?.router?.routeToFlow($0) },
      proceed: proceed)
  }
}
