// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineRIBs
import ModaalSpriteKitRIBs
import PFGameMonetizationSpriteKitRIBs

protocol SettingsRouting: NodeRouting {}

protocol SettingsListener: AnyObject {
  func settingsDidClose()
  /// Manage subscription: the parent opens the flow at `.manageSubscription`.
  func settingsWantsManageSubscription()
}

struct SettingsState: Equatable {
  /// Manage subscription shows only while access is `.subscribed`.
  var showsManageSubscription: Bool
  var usesPlainSkin: Bool
  var language: PlaygroundSettings.Language
}

protocol SettingsPresentable: Presentable {
  var handler: SettingsPresentableListener? { get set }
  func show(_ state: SettingsState)
}

protocol SettingsPresentableListener: AnyObject {
  func manageSubscriptionTapped()
  func skinTapped()
  func languageTapped(_ language: PlaygroundSettings.Language)
  func closeTapped()
}

/// Settings: Manage subscription while subscribed, the cards' look, and the language.
final class SettingsInteractor: PresentableInteractor<SettingsPresentable>, SettingsInteractable,
  SettingsPresentableListener {

  weak var listener: SettingsListener?

  init(presenter: SettingsPresentable, access: PremiumAccessing, settings: PlaygroundSettings) {
    self.access = access
    self.settings = settings
    super.init(presenter: presenter)
    presenter.handler = self
  }

  override func didBecomeActive() {
    super.didBecomeActive()
    let settings = settings
    access.access
      .combineLatest(settings.changes.prepend(()))
      .map { access, _ in
        SettingsState(
          showsManageSubscription: access == .subscribed,
          usesPlainSkin: settings.usesPlainSkin,
          language: settings.language)
      }
      .removeDuplicates()
      .sink { [weak self] in self?.presenter.show($0) }
      .cancelOnDeactivate(interactor: self)
  }

  func manageSubscriptionTapped() {
    guard access.currentAccess == .subscribed else { return }
    listener?.settingsWantsManageSubscription()
  }

  func skinTapped() {
    settings.usesPlainSkin.toggle()
  }

  func languageTapped(_ language: PlaygroundSettings.Language) {
    settings.language = language
  }

  func closeTapped() {
    listener?.settingsDidClose()
  }

  // MARK: - Private

  private let access: PremiumAccessing
  private let settings: PlaygroundSettings
}
