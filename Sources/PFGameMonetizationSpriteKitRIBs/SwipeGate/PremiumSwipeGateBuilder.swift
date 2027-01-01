// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import ModaalSpriteKitRIBs
import SpriteKit

/// The swipe gate's words, in the language the app shows.
public protocol PremiumSwipeGateTextProviding {
  /// The card's title, such as "Parents zone".
  var gateTitle: String { get }
  /// What to do, such as "To continue, swipe up with 2 fingers".
  func gateText(_ direction: PremiumSwipeDirection) -> String
  /// What VoiceOver says in place of `gateText`, since it keeps two-finger swipes for itself: "To
  /// continue, swipe up with 3 fingers".
  func spokenGateText(_ direction: PremiumSwipeDirection) -> String
  /// The swipe's name in the list of actions that VoiceOver, Switch Control and Voice Control offer:
  /// "Swipe up".
  func gateAction(_ direction: PremiumSwipeDirection) -> String
}

/// What the swipe gate needs from its parent.
public protocol PremiumSwipeGateDependency: Dependency {
  /// The gate's card looks like the premium cards.
  var premiumSkin: PremiumSkin { get }
  /// The close icon's name, and the direction the language is written in.
  var premiumTextProvider: PremiumTextProviding { get }
  var premiumSwipeGateTexts: PremiumSwipeGateTextProviding { get }
  var premiumClock: PremiumClock { get }
}

/// Builds a parents' gate for an app without one of its own: a card in the look of the premium cards
/// that asks for a swipe with two fingers in a random direction. The flow puts it in front of a price
/// or a link.
public final class PremiumSwipeGateBuilder: Builder<PremiumSwipeGateDependency>, PremiumGateBuildable {

  /// - Parameters:
  ///   - art: The picture over the title, for a direction and the height of the cards' art: two
  ///     fingers that go that way. It may come out lower or taller than that height.
  ///   - direction: The way a new gate asks for.
  public init(
    dependency: PremiumSwipeGateDependency,
    art: @escaping (PremiumSwipeDirection, CGFloat) -> SKNode? = { _, _ in nil },
    direction: @escaping () -> PremiumSwipeDirection = { PremiumSwipeDirection.allCases.randomElement() ?? .up }
  ) {
    self.art = art
    self.direction = direction
    super.init(dependency: dependency)
  }

  public func build(withListener listener: PremiumGateListener) -> NodeRouting {
    nonisolated(unsafe) let dependency = dependency
    nonisolated(unsafe) let art = art
    let direction = direction()
    let node = onMain {
      PremiumSwipeGateNode(
        direction: direction, texts: dependency.premiumSwipeGateTexts, skin: dependency.premiumSkin,
        appTexts: PremiumTexts(provider: dependency.premiumTextProvider), art: art)
    }
    let interactor = PremiumSwipeGateInteractor(
      presenter: node, clock: dependency.premiumClock, skin: dependency.premiumSkin)
    interactor.listener = listener
    return PremiumSwipeGateRouter(interactor: interactor, node: node)
  }

  // MARK: - Private

  private let art: (PremiumSwipeDirection, CGFloat) -> SKNode?
  private let direction: () -> PremiumSwipeDirection
}

final class PremiumSwipeGateRouter: Router<Interactable>, NodeRouting {

  let node: NodeControllable

  init(interactor: Interactable, node: NodeControllable) {
    self.node = node
    super.init(interactor: interactor)
  }
}
