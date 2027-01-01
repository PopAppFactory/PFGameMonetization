// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import SpriteKit
import UIKit

/// A card over a wash that dims the scene: it slides up into the centre of the skin's
/// `cardArea(on:)`, off any covered region, and slides down out of the scene. A touch outside the
/// card, or on the close icon, calls `closeTapped()`. Subclasses put their content on `card` in
/// `layoutCard(_:)`. The premium cards are one; an app's parents' gate can be another.
///
/// VoiceOver finds only what is on the card while it is in the scene. It goes to the card once the
/// card is up, and back to the scene once the card has gone; its escape gesture closes the card.
open class PremiumPopoverHost: SKNode {

  /// The slide's length.
  public nonisolated static let slideDuration: TimeInterval = 0.3
  /// The card's zPosition over the wash, which stands at 0.
  public nonisolated static let cardZPosition: CGFloat = 10
  /// The close icon's name.
  public nonisolated static let closeName = PremiumCardAction.close.identifier

  public let skin: PremiumSkin
  public let isRightToLeft: Bool
  /// The node that slides; it holds the card's background, and the subclass's content.
  public let card = SKNode()
  /// The layout of the last `layout(with:)`.
  public private(set) var layout: PremiumCardLayout?
  /// The scene's, as the last `layout(with:)` was given them.
  public private(set) var metrics: PremiumSceneMetrics?
  /// The card's size from the last `layoutCard(_:)`.
  public private(set) var cardSize: CGSize = .zero
  /// Where the card rests, in this node's coordinates.
  public private(set) var cardCentre: CGPoint = .zero
  /// The close icon; nil while `isClosable` is false or before the first layout.
  public private(set) var closeButton: Button?

  /// Whether the card shows a close icon and closes on a touch outside it.
  public var isClosable = true {
    didSet { if oldValue != isClosable { relayout() } }
  }

  /// What VoiceOver says for the close icon, in the app's language. An app's own popup sets it, from
  /// `PremiumText.close` or a text of its own.
  public var closeLabel = "Close" {
    didSet { closeButton?.accessibilityLabel = closeLabel }
  }

  /// While true the close icon is disabled and a touch outside the card does nothing.
  public var isInteractionPaused = false {
    didSet { closeButton?.isEnabled = !isInteractionPaused }
  }

  public init(skin: PremiumSkin, isRightToLeft: Bool) {
    self.skin = skin
    self.isRightToLeft = isRightToLeft
    super.init()
    isUserInteractionEnabled = false
    accessibilityViewIsModal = true
    washHolder.alpha = 0
    washHolder.isHidden = true
    addChild(washHolder)
    washHolder.onTouchEnded = { [weak self] point in self?.touchEnded(at: point) }
    // SpriteKit adds a node's zPosition to its parent's: the card's background, at -2 in the card,
    // must still stand over the wash.
    card.zPosition = Self.cardZPosition
    addChild(card)
    cardTouches.zPosition = -1
    card.addChild(cardTouches)
  }

  @available(*, unavailable)
  public required init?(coder aDecoder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  // MARK: - Subclass hooks

  /// Builds the card's content on `card` for `layout`, centred on its origin, and returns the
  /// card's size. Called on each layout.
  open func layoutCard(_ layout: PremiumCardLayout) -> CGSize {
    .zero
  }

  /// The close icon was touched, or the scene outside the card, or VoiceOver's escape gesture made.
  open func closeTapped() {}

  /// The card's texts and controls in the order VoiceOver reads them, without the close icon, which
  /// comes last. Read after each `layoutCard(_:)`. While it is empty, VoiceOver finds every element
  /// on the card, row by row.
  open var readingOrder: [SKNode] { [] }

  // MARK: - Layout

  /// Lays the card out on a scene. Run it again whenever the scene's size or safe area changes. To
  /// keep the card inside a frame of the app's own, override the skin's `cardArea(on:)`.
  public final func layout(with metrics: PremiumSceneMetrics) {
    self.metrics = metrics
    let metrics = metrics.placed(by: skin)
    var layout = skin.layout(for: metrics)
    var size = layoutCard(layout)
    // A card of a fixed height is full more often, so its type shrinks in finer steps.
    let (factor, steps): (CGFloat, Int) = layout.height == nil ? (0.88, 3) : (0.95, 7)
    var shrinks = 0
    while size.height > layout.fixedHeight ?? layout.maximumHeight, shrinks < steps {
      layout = layout.scaled(by: factor)
      size = layoutCard(layout)
      shrinks += 1
    }
    self.layout = layout
    cardSize = size

    background?.removeFromParent()
    let background = skin.cardBackground(size: size, cornerRadius: layout.cornerRadius)
    background.zPosition = -2
    card.addChild(background)
    self.background = background
    cardTouches.size = size

    wash?.removeFromParent()
    let wash = skin.wash(size: metrics.frame.size)
    wash.position = CGPoint(x: metrics.frame.midX, y: metrics.frame.midY)
    washHolder.addChild(wash)
    self.wash = wash
    washHolder.size = metrics.frame.size
    washHolder.position = wash.position
    wash.position = .zero

    layoutCloseButton(layout)
    listContent()
    cardCentre = Self.cardCentre(
      size: size, safeArea: metrics.safeArea, coveredRegions: metrics.coveredRegions)
    if !isSliding {
      card.position = isShown ? cardCentre : hiddenPosition
      if isShown { VoiceOver.layoutChanged() }
    }
  }

  /// Lays the card out on its scene as soon as it is in one and slides it up, then lays it out
  /// again whenever the scene's size or safe area changes. For an app's own popup; the flow lays
  /// out its cards itself.
  public func followScene() {
    watchScene(skin: skin) { [weak self] metrics in
      guard let self else { return }
      let first = self.metrics == nil
      self.layout(with: metrics)
      if first { self.slideIn() }
    }
  }

  /// Lays the card out again on the last metrics.
  public final func relayout() {
    guard let metrics else { return }
    layout(with: metrics)
  }

  /// Where a card of `size` rests: the centre of the area it stands in, moved the least distance
  /// that clears every covered region while it stays in that area. Where nothing clears them all,
  /// the centre.
  public static func cardCentre(size: CGSize, safeArea: CGRect, coveredRegions: [CGRect]) -> CGPoint {
    let centre = CGPoint(x: safeArea.midX, y: safeArea.midY)
    func rect(at point: CGPoint) -> CGRect {
      CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height)
    }
    func clears(_ point: CGPoint) -> Bool {
      let card = rect(at: point)
      return coveredRegions.allSatisfy { !card.intersects($0) }
        && safeArea.insetBy(dx: -0.5, dy: -0.5).contains(card)
    }
    let regions = coveredRegions.filter { rect(at: centre).intersects($0) }
    guard !regions.isEmpty else { return centre }
    var candidates: [CGPoint] = []
    for region in coveredRegions {
      candidates.append(CGPoint(x: centre.x, y: region.minY - size.height / 2))
      candidates.append(CGPoint(x: centre.x, y: region.maxY + size.height / 2))
      candidates.append(CGPoint(x: region.minX - size.width / 2, y: centre.y))
      candidates.append(CGPoint(x: region.maxX + size.width / 2, y: centre.y))
    }
    let best = candidates
      .filter(clears)
      .min { hypot($0.x - centre.x, $0.y - centre.y) < hypot($1.x - centre.x, $1.y - centre.y) }
    return best ?? centre
  }

  // MARK: - Slides

  /// Whether the card is up, or on its way up.
  public private(set) var isShown = false

  /// Slides the card up and fades the wash in; at once when the node is not on a screen.
  public func slideIn(completion: (() -> Void)? = nil) {
    isShown = true
    listContent()
    slide(to: cardCentre, washAlpha: 1, timing: .easeOut, completion: completion)
  }

  /// Slides the card down out of the scene and fades the wash out; at once when the node is not on
  /// a screen.
  public func slideOut(completion: (() -> Void)? = nil) {
    isShown = false
    listContent()
    slide(to: hiddenPosition, washAlpha: 0, timing: .easeIn, completion: completion)
  }

  /// Slides the card out under another that takes its place. VoiceOver goes to that one, so it is
  /// not told that this one has gone.
  public func slideOutUnderTheNext(completion: (() -> Void)? = nil) {
    isReplaced = true
    slideOut(completion: completion)
  }

  // MARK: - Touches

  /// A touch ended at `point` in this node's coordinates, on no control: outside the card it closes
  /// the card. The tests call it for a touch.
  public func touchEnded(at point: CGPoint) {
    guard isClosable, !isInteractionPaused, isShown else { return }
    let rect = CGRect(
      x: cardCentre.x - cardSize.width / 2, y: cardCentre.y - cardSize.height / 2,
      width: cardSize.width, height: cardSize.height)
    guard !rect.contains(point) else { return }
    closeTapped()
  }

  // MARK: - VoiceOver

  /// VoiceOver's two-finger scrub closes the card, as a touch outside it does.
  open override func accessibilityPerformEscape() -> Bool {
    guard isClosable, !isInteractionPaused, isShown else { return false }
    closeTapped()
    return true
  }

  // MARK: - Private

  private let washHolder = TouchSwallowingSprite()
  private let cardTouches = TouchSwallowingSprite()
  private var wash: SKNode?
  private var background: SKNode?
  private var isSliding = false
  /// Whether another card takes this one's place.
  private var isReplaced = false
  private var slideCompletion: (() -> Void)?

  private var hiddenPosition: CGPoint {
    let bottom = metrics?.frame.minY ?? 0
    return CGPoint(x: cardCentre.x, y: bottom - cardSize.height / 2 - 8)
  }

  private func layoutCloseButton(_ layout: PremiumCardLayout) {
    closeButton?.removeFromParent()
    closeButton = nil
    guard isClosable else { return }
    let side = layout.closeSide
    let button = Button(texture: skin.closeIconTexture(side: side, pressed: false), size: CGSize(width: side, height: side))
    button.setTexture(skin.closeIconTexture(side: side, pressed: true), forState: .highlighted)
    let target = max(side, PremiumCardLayout.minimumTarget)
    button.touchBounds = CGRect(x: -target / 2, y: -target / 2, width: target, height: target)
    button.name = Self.closeName
    button.accessibilityIdentifier = Self.closeName
    button.accessibilityLabel = closeLabel
    let x = cardSize.width / 2 - layout.closeInset - side / 2
    button.position = CGPoint(x: isRightToLeft ? -x : x, y: cardSize.height / 2 - layout.closeInset - side / 2)
    button.zPosition = 3
    button.isEnabled = !isInteractionPaused
    button.action = { [weak self] in self?.closeTapped() }
    card.addChild(button)
    closeButton = button
  }

  private func slide(to position: CGPoint, washAlpha: CGFloat, timing: SKActionTimingMode, completion: (() -> Void)?) {
    card.removeAction(forKey: "slide")
    washHolder.removeAction(forKey: "slide")
    let pending = slideCompletion
    slideCompletion = nil
    pending?()
    if washAlpha > 0 { washHolder.isHidden = false }
    guard scene?.view != nil, !UIAccessibility.isReduceMotionEnabled else {
      card.position = position
      washHolder.alpha = washAlpha
      washHolder.isHidden = washAlpha == 0
      isSliding = false
      completion?()
      announceSlide()
      return
    }
    isSliding = true
    slideCompletion = completion
    let move = SKAction.move(to: position, duration: Self.slideDuration)
    move.timingMode = timing
    washHolder.run(.fadeAlpha(to: washAlpha, duration: Self.slideDuration), withKey: "slide")
    card.run(.sequence([move, .run { [weak self] in
      guard let self else { return }
      self.isSliding = false
      self.washHolder.isHidden = washAlpha == 0
      let completion = self.slideCompletion
      self.slideCompletion = nil
      completion?()
      self.announceSlide()
    }]), withKey: "slide")
  }

  /// Gives VoiceOver what is on the card, in the reading order. Nothing on a leaving card can be
  /// used, and what is under it is still covered, so VoiceOver finds nothing then.
  private func listContent() {
    guard isShown else {
      card.accessibilityElements = []
      return
    }
    let content = readingOrder
    card.accessibilityElements = content.isEmpty ? nil : content + [closeButton].compactMap { $0 }
  }

  /// Sends VoiceOver to the card that is up, or back to what is under the one that has gone.
  private func announceSlide() {
    if isShown {
      VoiceOver.screenChanged(to: readingOrder.first)
    } else if !isReplaced {
      VoiceOver.screenChanged()
    }
  }
}

/// A sprite that takes every touch on it, so nothing under it hears one, and reports where each
/// touch ended.
final class TouchSwallowingSprite: SKSpriteNode {

  var onTouchEnded: ((CGPoint) -> Void)?

  init() {
    super.init(texture: nil, color: .clear, size: .zero)
    isUserInteractionEnabled = true
  }

  @available(*, unavailable)
  required init?(coder aDecoder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let parent, let touch = touches.first else { return }
    onTouchEnded?(touch.location(in: parent))
  }
}
