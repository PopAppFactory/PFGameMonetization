// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSupport
import SpriteKit
import UIKit

/// The swipe gate's card: the app's picture of the swipe, a title and what to do.
///
/// VoiceOver keeps two-finger swipes for itself and passes three-finger ones on as scrolls, so it asks
/// for three. It also offers the four directions as actions, as Switch Control and Voice Control do.
final class PremiumSwipeGateNode: PremiumPopoverHost, @preconcurrency PremiumSwipeGatePresentable {

  /// The gate's name, and the identifiers of its two texts.
  nonisolated static let identifier = "premium.gate"
  nonisolated static let titleIdentifier = "gate.title"
  nonisolated static let textIdentifier = "gate.text"

  var swiped: AnyActionHandler<PremiumSwipeShield.Swipe.Answer>?
  var touched: AnyActionHandler<Bool>?
  var closed: AnyActionHandler<Void>?

  let direction: PremiumSwipeDirection
  /// Takes the touches while the gate is up.
  let shield: PremiumSwipeShield
  private(set) var titleLabel: PremiumSpokenLabel?
  private(set) var textLabel: PremiumSpokenLabel?
  private(set) var artNode: SKNode?

  /// - Parameter isVoiceOverRunning: Whether the gate asks for three fingers.
  init(
    direction: PremiumSwipeDirection, texts: PremiumSwipeGateTextProviding, skin: PremiumSkin, appTexts: PremiumTexts,
    art: @escaping (PremiumSwipeDirection, CGFloat) -> SKNode?,
    isVoiceOverRunning: @escaping () -> Bool = { UIAccessibility.isVoiceOverRunning }
  ) {
    self.direction = direction
    self.texts = texts
    self.drawArt = art
    self.isVoiceOverRunning = isVoiceOverRunning
    shield = PremiumSwipeShield(direction: direction)
    super.init(skin: skin, isRightToLeft: appTexts.isRightToLeft)
    name = Self.identifier
    closeLabel = appTexts.text(.close)

    // Over the card's content and under its close icon, at 3.
    shield.zPosition = 2
    shield.onAnswer = { [weak self] in self?.swiped?.invoke($0) }
    shield.onTouched = { [weak self] in self?.touched?.invoke($0) }
    card.addChild(shield)
    followScene()
  }

  // MARK: - PremiumSwipeGatePresentable

  func leave(completion: @escaping () -> Void) {
    shield.removeFromParent()
    isInteractionPaused = true
    slideOut(completion: completion)
  }

  // MARK: - PremiumPopoverHost

  override func closeTapped() {
    closed?.invoke()
  }

  override var readingOrder: [SKNode] {
    [titleLabel, textLabel].compactMap { $0 }
  }

  override func layoutCard(_ layout: PremiumCardLayout) -> CGSize {
    contentNode.removeFromParent()
    contentNode = SKNode()
    contentNode.zPosition = 1
    card.addChild(contentNode)

    // As tall as it is drawn: two rows that point up are taller than two that point to the side.
    let art = art(layout, height: layout.artHeight) { [drawArt, direction] in drawArt(direction, $0) }
      .map { Piece(node: $0.node, height: $0.node.calculateAccumulatedFrame().height, gap: $0.gap) }
    artNode = art?.node
    let title = title(texts.gateTitle, identifier: Self.titleIdentifier, isUnderArt: art != nil, layout: layout)
    titleLabel = title.label
    let text = paragraph(texts.gateText(direction), identifier: Self.textIdentifier, gap: 0, layout: layout)
    textLabel = text.label

    let spoken = texts.spokenGateText(direction)
    // VoiceOver starts on the title: it says what to do right after it.
    title.label.accessibilityHint = spoken
    text.label.spokenInstead = { [isVoiceOverRunning] in isVoiceOverRunning() ? spoken : nil }
    // Without it Switch Control passes a plain text by.
    text.label.accessibilityRespondsToUserInteraction = true
    return stack([art, title.piece, text.piece].compactMap { $0 }, on: contentNode, layout: layout)
  }

  // MARK: - VoiceOver, Switch Control and Voice Control

  override func accessibilityScroll(_ direction: UIAccessibilityScrollDirection) -> Bool {
    guard let way = PremiumSwipeDirection(scroll: direction) else { return false }
    swipeSpoken(way)
    return true
  }

  /// Offered on everything on the card. All four, so that choosing the asked one is still up to the
  /// grown-up.
  override var accessibilityCustomActions: [UIAccessibilityCustomAction]? {
    get { spokenActions }
    set {}
  }

  // MARK: - Private

  private let texts: PremiumSwipeGateTextProviding
  private let drawArt: (PremiumSwipeDirection, CGFloat) -> SKNode?
  private let isVoiceOverRunning: () -> Bool
  private var contentNode = SKNode()

  private lazy var spokenActions = PremiumSwipeDirection.allCases.map { way in
    UIAccessibilityCustomAction(name: texts.gateAction(way)) { [weak self] _ in
      self?.swipeSpoken(way)
      return true
    }
  }

  private func swipeSpoken(_ way: PremiumSwipeDirection) {
    swiped?.invoke(way == direction ? .passed : .failed)
  }
}
