// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import UIKit

final class FlowListenerSpy: PremiumFlowListener {
  var closes = 0
  func premiumFlowDidClose() { closes += 1 }
}

final class FlowDependencyStub: PremiumFlowDependency {
  let access: PremiumAccessStub
  let promptStore = InMemoryPremiumStore()
  let gate: PremiumGateBuilderStub
  /// Whether the app has a parents' gate, `gate`.
  let hasGate: Bool
  let skin: SkinSpy
  let texts: PremiumTextProviderStub
  let clock = PremiumClockFake()
  private(set) var opened: [URL] = []
  let links = PremiumLinks(privacy: URL(string: "https://example.com/privacy"), terms: URL(string: "https://example.com/terms"))
  lazy var policy = PremiumPromptPolicy(promptStore: promptStore)

  @MainActor
  init(access: PremiumAccessStub = PremiumAccessStub(), language: String = "en", hasGate: Bool = true) {
    self.access = access
    self.hasGate = hasGate
    gate = PremiumGateBuilderStub()
    skin = SkinSpy()
    texts = PremiumTextProviderStub(language: language)
  }

  var premiumAccess: PremiumAccessing { access }
  var premiumPromptPolicy: PremiumPromptPolicy { policy }
  var premiumGateBuilder: PremiumGateBuildable { hasGate ? gate : PremiumNoGate() }
  var premiumSkin: PremiumSkin { skin }
  var premiumTextProvider: PremiumTextProviding { texts }
  var premiumClock: PremiumClock { clock }
  var premiumLinks: PremiumLinks { links }
  var premiumOpenURL: (URL) -> Void { { [weak self] in self?.opened.append($0) } }
  var premiumWindowScene: UIWindowScene? { nil }
}
