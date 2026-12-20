// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

/// A round: tiles numbered 1 to `count`, tapped in order.
struct GameRound: Equatable {
  let count: Int
  /// The number the next right tap shows.
  private(set) var next = 1

  init(count: Int = 6) {
    self.count = count
  }

  var isFinished: Bool { next > count }

  /// Whether `number` has been tapped.
  func isDone(_ number: Int) -> Bool { number < next }

  /// A tap on `number`: right when it is the next.
  @discardableResult
  mutating func tap(_ number: Int) -> Bool {
    guard !isFinished, number == next else { return false }
    next += 1
    return true
  }
}

/// The two levels: the first is free, the second needs Premium.
enum GameLevel: Int, CaseIterable {
  case free = 1
  case premium = 2

  var title: String {
    switch self {
    case .free: "Level 1 · free"
    case .premium: "Level 2 · Premium"
    }
  }
}
