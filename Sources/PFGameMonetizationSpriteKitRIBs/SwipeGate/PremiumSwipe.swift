// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CoreGraphics
import UIKit

/// The way a gate asks two fingers to swipe.
public enum PremiumSwipeDirection: CaseIterable, Sendable {
  case up, down, left, right

  /// The way three fingers went when VoiceOver, which keeps two-finger swipes for itself, asks for
  /// this scroll. iOS names the way through the content: fingers that go up bring what is further
  /// down. Nil for a scroll of another kind.
  public init?(scroll: UIAccessibilityScrollDirection) {
    switch scroll {
    case .down: self = .up
    case .up: self = .down
    case .right: self = .left
    case .left: self = .right
    default: return nil
    }
  }

  /// The turn from `right`, counterclockwise: a picture that points to the right turns by it.
  public var angle: CGFloat {
    switch self {
    case .right: 0
    case .up: .pi / 2
    case .left: .pi
    case .down: -.pi / 2
    }
  }

  /// The way from one point to another `distance` or more away, y up: the axis the finger moved
  /// further along decides.
  init?(from start: CGPoint, to end: CGPoint, distance: CGFloat) {
    let dx = end.x - start.x, dy = end.y - start.y
    guard hypot(dx, dy) >= distance else { return nil }
    if abs(dx) > abs(dy) {
      self = dx > 0 ? .right : .left
    } else {
      self = dy > 0 ? .up : .down
    }
  }
}

/// The gate's rule: two fingers that travel together in the asked direction pass, and a finger that
/// lifts without that swipe fails. It answers once.
///
/// It reads no touch itself: `PremiumSwipeShield` tells it what the fingers do, in scene points.
struct PremiumTwoFingerSwipe<Finger: Hashable> {

  enum Answer: Equatable { case passed, failed }

  /// How far both fingers travel before the swipe counts, in points.
  static var distance: CGFloat { 50 }

  init(direction: PremiumSwipeDirection) {
    self.direction = direction
  }

  /// Whether a finger is on the gate.
  var isTouched: Bool { !fingers.isEmpty }

  mutating func began(_ finger: Finger, at point: CGPoint) {
    fingers[finger] = (start: point, last: point)
  }

  /// Fingers that moved in one event, and where they are now.
  mutating func moved(_ points: [Finger: CGPoint]) -> Answer? {
    for (finger, point) in points { fingers[finger]?.last = point }
    guard !isAnswered, fingers.count == 2,
          fingers.values.allSatisfy({
            PremiumSwipeDirection(from: $0.start, to: $0.last, distance: Self.distance) == direction
          })
    else { return nil }
    isAnswered = true
    return .passed
  }

  /// Fingers that lifted in one event.
  mutating func ended(_ lifted: [Finger]) -> Answer? {
    let count = fingers.count
    lifted.forEach { fingers[$0] = nil }
    guard !isAnswered, fingers.count < count else { return nil }
    isAnswered = true
    return .failed
  }

  /// Fingers the system took away, for a notification or a gesture of its own. They answer nothing.
  mutating func cancelled(_ taken: [Finger]) {
    taken.forEach { fingers[$0] = nil }
  }

  // MARK: - Private

  private let direction: PremiumSwipeDirection
  private var fingers: [Finger: (start: CGPoint, last: CGPoint)] = [:]
  private var isAnswered = false
}
