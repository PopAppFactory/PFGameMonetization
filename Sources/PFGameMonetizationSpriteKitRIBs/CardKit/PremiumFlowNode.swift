// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitRIBs
import ModaalSupport
import SpriteKit

/// The card kit's presenter for the flow: one premium card at a time, the gate over it. It lays
/// itself out on its scene; a test calls `layout(with:)`.
public final class PremiumFlowNode: SKNode, @preconcurrency PremiumFlowPresentable,
  @preconcurrency PremiumFlowViewControllable {

  public static let identifier = "premium.flow"

  public var actionHandler: AnyActionHandler<PremiumCardAction>?
  /// The card that is up, or sliding up.
  public private(set) var cardNode: PremiumCardNode?
  public private(set) var metrics: PremiumSceneMetrics?

  public init(skin: PremiumSkin, isRightToLeft: Bool) {
    self.skin = skin
    self.isRightToLeft = isRightToLeft
    super.init()
    name = Self.identifier
    watchScene(skin: skin) { [weak self] in self?.layout(with: $0) }
  }

  @available(*, unavailable)
  public required init?(coder aDecoder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  /// Lays the card out on a scene.
  public func layout(with metrics: PremiumSceneMetrics) {
    let first = self.metrics == nil
    self.metrics = metrics
    guard let cardNode else { return }
    cardNode.layout(with: metrics)
    if first { cardNode.slideIn() }
  }

  // MARK: - PremiumFlowViewControllable

  /// The `zPosition` of the card that is up. A card reaches about 20 above its own `zPosition`, so
  /// one that slides out under the next, at `leavingCardZPosition`, stays under all of it.
  static let cardZPosition: CGFloat = 50
  static let leavingCardZPosition: CGFloat = 1
  /// The gate's `zPosition`: over the card.
  public static let gateZPosition: CGFloat = 100

  public var gateParent: SKNode { self }

  public func placeGate(_ gate: NodeControllable) {
    gate.skNode.zPosition = Self.gateZPosition
    // VoiceOver finds the gate alone, and not the card under it.
    gate.skNode.accessibilityViewIsModal = true
  }

  // MARK: - PremiumFlowPresentable

  public func show(_ card: PremiumCard) {
    if let old = cardNode {
      old.onAction = nil
      old.zPosition = Self.leavingCardZPosition
      old.slideOutUnderTheNext { [weak old] in old?.removeFromParent() }
    }
    let node = PremiumCardNode(card: card, skin: skin, isRightToLeft: isRightToLeft)
    node.zPosition = Self.cardZPosition
    node.onAction = { [weak self] action in
      guard let self else { return }
      self.actionHandler?.invoke(action)
    }
    addChild(node)
    cardNode = node
    if let metrics {
      node.layout(with: metrics)
      node.slideIn()
    }
  }

  public func update(_ card: PremiumCard) {
    cardNode?.update(card)
  }

  public func hideCard(completion: @escaping () -> Void) {
    guard let node = cardNode else {
      completion()
      return
    }
    cardNode = nil
    node.onAction = nil
    node.slideOut { [weak node] in
      node?.removeFromParent()
      completion()
    }
  }

  public func setBusy(_ busy: Bool) {
    cardNode?.setBusy(busy)
  }

  // MARK: - Private

  private let skin: PremiumSkin
  private let isRightToLeft: Bool
}
