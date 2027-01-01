// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import Foundation
import UIKit

/// What the flow needs from its parent.
public protocol PremiumFlowDependency: Dependency {
  var premiumAccess: PremiumAccessing { get }
  /// This launch's policy; the flow tells it when the start card closes.
  var premiumPromptPolicy: PremiumPromptPolicy { get }
  /// The app's parents' gate; `PremiumNoGate()` for an app that is not for children.
  var premiumGateBuilder: PremiumGateBuildable { get }
  /// The cards' pictures, fonts, colours and sound, and their layout.
  var premiumSkin: PremiumSkin { get }
  /// The app's four texts and its language.
  var premiumTextProvider: PremiumTextProviding { get }
  var premiumClock: PremiumClock { get }
  /// The privacy policy and the terms, usually `PremiumLinks(configuration:)`.
  var premiumLinks: PremiumLinks { get }
  /// Opens the privacy policy and the terms.
  var premiumOpenURL: (URL) -> Void { get }
  /// The scene Manage subscription opens in.
  var premiumWindowScene: UIWindowScene? { get }
}

public protocol PremiumFlowBuildable: Buildable {
  /// The flow on the card kit's `PremiumFlowNode`, opening on `entry`. Call it on the main thread,
  /// as a RIB's router runs.
  func build(withListener listener: PremiumFlowListener, entry: PremiumFlowEntry) -> PremiumFlowRouting
  /// The flow on the app's own presenter, for a look the card kit cannot take.
  func build(
    withListener listener: PremiumFlowListener,
    entry: PremiumFlowEntry,
    presenter: PremiumFlowPresentable & PremiumFlowViewControllable
  ) -> PremiumFlowRouting
}

/// Builds the flow: Premium's cards and the parents' gate between them.
public final class PremiumFlowBuilder: Builder<PremiumFlowDependency>, PremiumFlowBuildable {

  public override init(dependency: PremiumFlowDependency) {
    super.init(dependency: dependency)
  }

  public func build(withListener listener: PremiumFlowListener, entry: PremiumFlowEntry) -> PremiumFlowRouting {
    nonisolated(unsafe) let skin = dependency.premiumSkin
    let isRightToLeft = dependency.premiumTextProvider.isRightToLeft
    let node = onMain { PremiumFlowNode(skin: skin, isRightToLeft: isRightToLeft) }
    return build(withListener: listener, entry: entry, presenter: node)
  }

  public func build(
    withListener listener: PremiumFlowListener,
    entry: PremiumFlowEntry,
    presenter: PremiumFlowPresentable & PremiumFlowViewControllable
  ) -> PremiumFlowRouting {
    let dependency = dependency
    let access = dependency.premiumAccess
    let gateBuilder = dependency.premiumGateBuilder
    let machine = PremiumFlowMachine(
      entry: entry,
      texts: PremiumTexts(provider: dependency.premiumTextProvider),
      links: dependency.premiumLinks,
      prices: access.currentPrices,
      hasGate: !(gateBuilder is PremiumNoGate))
    let interactor = PremiumFlowInteractor(
      presenter: presenter,
      runner: PremiumFlowRunner(
        machine: machine,
        access: access,
        policy: dependency.premiumPromptPolicy,
        clock: dependency.premiumClock),
      skin: dependency.premiumSkin,
      openLink: dependency.premiumOpenURL,
      windowScene: { [weak dependency] in dependency?.premiumWindowScene })
    interactor.listener = listener
    return PremiumFlowRouter(interactor: interactor, view: presenter, gateBuilder: gateBuilder)
  }
}
