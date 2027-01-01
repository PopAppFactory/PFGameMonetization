// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import SpriteKit
import UIKit

/// A clear sprite far larger than any screen: it takes every touch while the gate is up, and reads
/// the swipe from them, so a swipe may start beside the card.
final class PremiumSwipeShield: SKSpriteNode {

  typealias Swipe = PremiumTwoFingerSwipe<ObjectIdentifier>

  /// The swipe came, or a finger lifted without it. Called once.
  var onAnswer: ((Swipe.Answer) -> Void)?
  /// True when a first finger is on the gate; false when the system has taken the last one away. A
  /// finger that lifts by itself brings an answer instead.
  var onTouched: ((Bool) -> Void)?

  init(direction: PremiumSwipeDirection) {
    swipe = Swipe(direction: direction)
    super.init(texture: nil, color: .clear, size: CGSize(width: 100_000, height: 100_000))
    isUserInteractionEnabled = true
  }

  @available(*, unavailable)
  required init?(coder aDecoder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  // MARK: - Touches

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let scene else { return }
    let wasTouched = swipe.isTouched
    for touch in touches { swipe.began(ObjectIdentifier(touch), at: touch.location(in: scene)) }
    if !wasTouched, swipe.isTouched { onTouched?(true) }
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let scene else { return }
    let points = touches.map { (ObjectIdentifier($0), $0.location(in: scene)) }
    if let answer = swipe.moved(Dictionary(uniqueKeysWithValues: points)) { onAnswer?(answer) }
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    if let answer = swipe.ended(touches.map(ObjectIdentifier.init)) { onAnswer?(answer) }
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
    let wasTouched = swipe.isTouched
    swipe.cancelled(touches.map(ObjectIdentifier.init))
    if wasTouched, !swipe.isTouched { onTouched?(false) }
  }

  // MARK: - Private

  private var swipe: Swipe
}
