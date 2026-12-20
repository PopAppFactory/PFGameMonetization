// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
@testable import Playground
import XCTest

@MainActor
final class SettingsTests: XCTestCase {

  private var access: PremiumAccessStub!
  private var settings: PlaygroundSettings!
  private var presenter: SettingsPresenterSpy!
  private var listener: SettingsListenerSpy!
  private var interactor: SettingsInteractor!

  override func setUp() async throws {
    access = PremiumAccessStub(access: .subscribed)
    settings = PlaygroundSettings(defaults: .forTest())
    presenter = SettingsPresenterSpy()
    listener = SettingsListenerSpy()
    interactor = SettingsInteractor(presenter: presenter, access: access, settings: settings)
    interactor.listener = listener
    interactor.activate()
  }

  override func tearDown() async throws {
    interactor.deactivate()
  }

  func testManageSubscriptionShowsOnlyWhileSubscribed() {
    XCTAssertEqual(presenter.shown.last?.showsManageSubscription, true)
    access.accessSubject.send(.lifetime)
    XCTAssertEqual(presenter.shown.last?.showsManageSubscription, false)
    access.accessSubject.send(.trial(endsOn: Date(timeIntervalSince1970: 1_900_000_000)))
    XCTAssertEqual(presenter.shown.last?.showsManageSubscription, false)
  }

  func testManageSubscriptionAsksTheParentOnlyWhileSubscribed() {
    interactor.manageSubscriptionTapped()
    XCTAssertEqual(listener.manages, 1)
    access.accessSubject.send(.ended)
    interactor.manageSubscriptionTapped()
    XCTAssertEqual(listener.manages, 1)
  }

  func testTheSkinAndTheLanguageAreKept() {
    XCTAssertEqual(presenter.shown.last?.usesPlainSkin, false)
    interactor.skinTapped()
    XCTAssertTrue(settings.usesPlainSkin)
    XCTAssertEqual(presenter.shown.last?.usesPlainSkin, true)

    interactor.languageTapped(.ar)
    XCTAssertEqual(settings.language, .ar)
    XCTAssertEqual(presenter.shown.last?.language, .ar)
  }

  func testTheTextsFollowTheLanguageChosen() {
    let texts = PlaygroundTexts(settings: settings)
    settings.language = .de
    XCTAssertFalse(texts.isRightToLeft)
    settings.language = .ar
    XCTAssertTrue(texts.isRightToLeft)
    for language in [PlaygroundSettings.Language.en, .de, .ar] {
      settings.language = language
      for text in PremiumAppText.allCases {
        XCTAssertFalse(texts.text(text).isEmpty, "\(text) in \(language)")
      }
    }
  }

  func testCloseTellsTheParent() {
    interactor.closeTapped()
    XCTAssertEqual(listener.closes, 1)
  }
}

private final class SettingsPresenterSpy: SettingsPresentable {
  weak var handler: SettingsPresentableListener?
  var shown: [SettingsState] = []
  func show(_ state: SettingsState) { shown.append(state) }
}

private final class SettingsListenerSpy: SettingsListener {
  var closes = 0
  var manages = 0
  func settingsDidClose() { closes += 1 }
  func settingsWantsManageSubscription() { manages += 1 }
}
