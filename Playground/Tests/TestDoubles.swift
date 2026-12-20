// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation
import ModaalAppServices
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
@testable import Playground
import SpriteKit
import UIKit

final class URLOpenerSpy: URLOpening {
  var opened: [URL] = []
  func open(_ url: URL) { opened.append(url) }
}

final class MenuListenerSpy: MenuListener {
  var plays = 0
  func menuWantsToPlay() { plays += 1 }
}

final class GameListenerSpy: GameListener {
  var menus = 0
  func gameWantsMenu() { menus += 1 }
}

/// What the root gives the menu, the game and Settings, on test doubles: access as the test sends
/// it, a clock the test moves, and defaults of the test's own.
final class PlaygroundDependencyStub: MenuDependency, GameDependency, GateDependency {
  let access: PremiumAccessStub
  let promptStore = InMemoryPremiumStore()
  let gate: PremiumGateBuilderStub
  let clock = PremiumClockFake()
  let opener = URLOpenerSpy()
  let settings: PlaygroundSettings
  let textures: PlaygroundTextures
  let pilotPopup: PlaygroundPopup?
  let skin: PlainPremiumSkin
  private(set) var revalidations = 0
  lazy var policy = PremiumPromptPolicy(promptStore: promptStore) { [weak self] in self?.revalidations += 1 }

  @MainActor
  init(access: PremiumAccess, pilotPopup: PlaygroundPopup? = nil) {
    self.access = PremiumAccessStub(access: access)
    self.pilotPopup = pilotPopup
    gate = PremiumGateBuilderStub()
    skin = PlainPremiumSkin()
    textures = PlaygroundTextures()
    settings = PlaygroundSettings(defaults: .forTest())
  }

  var premiumAccess: PremiumAccessing { access }
  var premiumPromptPolicy: PremiumPromptPolicy { policy }
  var premiumGateBuilder: PremiumGateBuildable { gate }
  var premiumSkin: PremiumSkin { skin }
  var premiumTextProvider: PremiumTextProviding { PremiumTextProviderStub() }
  var premiumClock: PremiumClock { clock }
  var premiumLinks: PremiumLinks {
    PremiumLinks(privacy: URL(string: "https://example.com/privacy"), terms: URL(string: "https://example.com/terms"))
  }
  var urlOpener: URLOpening { opener }
  var premiumWindowScene: UIWindowScene? { nil }
}

extension SKNode {
  /// The first node under this one named `name`, at any depth.
  func descendant(named name: String) -> SKNode? {
    for child in children {
      if child.name == name { return child }
      if let found = child.descendant(named: name) { return found }
    }
    return nil
  }
}

extension UserDefaults {
  /// Defaults of the test's own, empty.
  static func forTest() -> UserDefaults {
    let name = "playground.tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
  }
}
