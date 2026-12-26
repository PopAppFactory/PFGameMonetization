// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import SpriteKit
import UIKit

/// What Play shows while the download's record is read: it takes every touch at once, and after
/// 0.3 seconds dims the scene and shows the skin's activity indicator. The app removes it when
/// `settledAccess()` answers.
///
/// VoiceOver finds the wait alone while it covers the scene, and says what iOS says for a spinning
/// indicator, "In progress", once the indicator shows.
public final class PremiumWaitNode: SKNode, UIAccessibilityIdentification {

  public static let identifier = PremiumIdentifier.wait
  public static let indicatorIdentifier = "premium.wait.indicator"
  /// How long the wait stays plain before the indicator shows.
  public static let indicatorDelay: TimeInterval = 0.3
  /// The indicator's side.
  public static let indicatorSide: CGFloat = 56

  /// The indicator, from the skin; hidden for the first 0.3 seconds.
  public let indicator: SKNode
  public var isIndicatorShown: Bool { !indicator.isHidden }

  public init(skin: PremiumSkin, clock: PremiumClock) {
    self.skin = skin
    indicator = skin.activityIndicator(side: Self.indicatorSide)
    super.init()
    name = Self.identifier
    zPosition = 10
    isAccessibilityElement = true
    accessibilityViewIsModal = true
    accessibilityIdentifier = Self.identifier
    addChild(touches)
    indicator.name = Self.indicatorIdentifier
    indicator.isHidden = true
    indicator.zPosition = 2
    addChild(indicator)
    timer = clock.schedule(after: Self.indicatorDelay) { [weak self] in self?.showIndicator() }
    watchScene(skin: skin) { [weak self] in self?.layout(with: $0) }
  }

  @available(*, unavailable)
  public required init?(coder aDecoder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  /// Covers `parent`, usually a scene, with a wait at `zPosition`, unless one covers it already.
  @discardableResult
  public static func show(
    on parent: SKNode, skin: PremiumSkin, clock: PremiumClock, zPosition: CGFloat
  ) -> PremiumWaitNode {
    if let shown = shown(on: parent) { return shown }
    let wait = PremiumWaitNode(skin: skin, clock: clock)
    wait.zPosition = zPosition
    parent.addChild(wait)
    return wait
  }

  /// Takes the wait off `parent`, if one covers it.
  public static func hide(from parent: SKNode) {
    guard let wait = shown(on: parent) else { return }
    wait.removeFromParent()
    // A wait that ends before its indicator shows is never spoken of.
    if wait.isIndicatorShown { VoiceOver.screenChanged() }
  }

  /// Covers the scene, and stands the indicator where a card would stand: in the middle of the
  /// skin's `cardArea(on:)`, off any covered region.
  public func layout(with metrics: PremiumSceneMetrics) {
    touches.size = metrics.frame.size
    touches.position = CGPoint(x: metrics.frame.midX, y: metrics.frame.midY)
    wash?.removeFromParent()
    let wash = skin.wash(size: metrics.frame.size)
    wash.position = touches.position
    wash.zPosition = 1
    wash.isHidden = indicator.isHidden
    addChild(wash)
    self.wash = wash
    indicator.position = PremiumPopoverHost.cardCentre(
      size: CGSize(width: Self.indicatorSide, height: Self.indicatorSide),
      safeArea: skin.cardArea(on: metrics), coveredRegions: metrics.coveredRegions)
  }

  /// Whether a touch at `point`, in this node's coordinates, is taken.
  public func takesTouch(at point: CGPoint) -> Bool {
    touches.isUserInteractionEnabled && touches.frame.contains(point)
  }

  // MARK: - Accessibility

  public var accessibilityIdentifier: String?

  /// What iOS says for its own activity indicator, in the app's language, unless the app gives
  /// another. UIKit names its indicator only while something reads the screen.
  public override var accessibilityLabel: String? {
    get { assignedLabel ?? systemIndicator.accessibilityLabel }
    set { assignedLabel = newValue }
  }

  // MARK: - Private

  private let skin: PremiumSkin
  private let touches = TouchSwallowingSprite()
  private var wash: SKNode?
  private var timer: AnyCancellable?
  /// Kept here: where a node has no label, SpriteKit answers with its `name`.
  private var assignedLabel: String?
  /// Read for its label alone, and never shown. It turns, or its label is "Progress halted".
  private lazy var systemIndicator: UIActivityIndicatorView = {
    let indicator = UIActivityIndicatorView()
    indicator.startAnimating()
    return indicator
  }()

  private static func shown(on parent: SKNode) -> PremiumWaitNode? {
    parent.children.lazy.compactMap { $0 as? PremiumWaitNode }.first
  }

  private func showIndicator() {
    timer = nil
    indicator.isHidden = false
    wash?.isHidden = false
    VoiceOver.screenChanged(to: self)
  }
}
