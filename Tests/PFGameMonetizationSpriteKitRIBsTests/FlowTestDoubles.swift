// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import Foundation
import ModaalAppServices
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import UIKit

final class URLOpenerSpy: URLOpening {
  var opened: [URL] = []
  func open(_ url: URL) { opened.append(url) }
}

final class FlowListenerSpy: PremiumFlowListener {
  var closes = 0
  func premiumFlowDidClose() { closes += 1 }
}

final class LifecycleStub: AppLifecycleObserving {
  let subject = PassthroughSubject<AppLifecycleEvent, Never>()
  var appLifecycle: AnyPublisher<AppLifecycleEvent, Never> { subject.eraseToAnyPublisher() }
}

final class FlowDependencyStub: PremiumFlowDependency {
  let access: PremiumAccessStub
  let promptStore = InMemoryPremiumStore()
  let gate: PremiumGateBuilderStub
  let skin: SkinSpy
  let texts: PremiumTextProviderStub
  let clock = PremiumClockFake()
  let opener = URLOpenerSpy()
  let links = PremiumLinks(privacy: URL(string: "https://example.com/privacy"), terms: URL(string: "https://example.com/terms"))
  lazy var policy = PremiumPromptPolicy(promptStore: promptStore)

  @MainActor
  init(access: PremiumAccessStub = PremiumAccessStub(), language: String = "en") {
    self.access = access
    gate = PremiumGateBuilderStub()
    skin = SkinSpy()
    texts = PremiumTextProviderStub(language: language)
  }

  var premiumAccess: PremiumAccessing { access }
  var premiumPromptPolicy: PremiumPromptPolicy { policy }
  var premiumGateBuilder: PremiumGateBuildable { gate }
  var premiumSkin: PremiumSkin { skin }
  var premiumTextProvider: PremiumTextProviding { texts }
  var premiumClock: PremiumClock { clock }
  var premiumLinks: PremiumLinks { links }
  var urlOpener: URLOpening { opener }
  var premiumWindowScene: UIWindowScene? { nil }
}
