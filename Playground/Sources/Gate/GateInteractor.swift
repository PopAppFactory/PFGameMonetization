// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CombineRIBs
import Foundation
import ModaalSpriteKitRIBs

protocol GateRouting: NodeRouting {}

protocol GateListener: AnyObject {
  func gateDidPass()
  func gateDidFail()
  func gateDidClose()
}

protocol GatePresentable: Presentable {
  var handler: GatePresentableListener? { get set }
  func showEntry(_ digits: [Int])
}

protocol GatePresentableListener: AnyObject {
  func digitTapped(_ digit: Int)
  func deleteTapped()
  func closeTapped()
}

/// The parents' gate: four digits of a year of birth. It passes at 18 or over.
final class GateInteractor: PresentableInteractor<GatePresentable>, GateInteractable, GatePresentableListener {

  static let adultAge = 18

  /// Held strongly: the adapter that forwards to the flow holds nothing back.
  var listener: GateListener?

  init(presenter: GatePresentable, now: @escaping () -> Date) {
    self.now = now
    super.init(presenter: presenter)
    presenter.handler = self
  }

  override func didBecomeActive() {
    super.didBecomeActive()
    presenter.showEntry(digits)
  }

  // MARK: - GatePresentableListener

  func digitTapped(_ digit: Int) {
    guard digits.count < 4 else { return }
    digits.append(digit)
    presenter.showEntry(digits)
    guard digits.count == 4 else { return }
    let year = digits.reduce(0) { $0 * 10 + $1 }
    if Self.passes(year: year, now: now()) {
      listener?.gateDidPass()
    } else {
      listener?.gateDidFail()
    }
  }

  func deleteTapped() {
    guard !digits.isEmpty else { return }
    digits.removeLast()
    presenter.showEntry(digits)
  }

  func closeTapped() {
    listener?.gateDidClose()
  }

  /// Whether someone born in `year` is 18 or over in `now`'s year, and the year is a real one.
  static func passes(year: Int, now: Date) -> Bool {
    let current = Calendar(identifier: .gregorian).component(.year, from: now)
    return year >= current - 120 && current - year >= adultAge
  }

  // MARK: - Private

  private let now: () -> Date
  private var digits: [Int] = []
}
