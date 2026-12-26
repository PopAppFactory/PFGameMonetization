// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import Combine
import UIKit

/// `-PilotShowAccess`: names the access in the corner of the app's window, over everything the app
/// shows, for an end-to-end test and its screenshots. It takes no touch.
///
/// A test finds it by `PremiumIdentifier.access`, also while a card, the gate or the wait is up, and
/// reads the access as its value: `notStarted`, `subscribed` and so on. Its state is the main
/// thread's.
final class PilotAccessLabel: @unchecked Sendable {

  init(access: AnyPublisher<PremiumAccess, Never>) {
    // The app builds this before it has a window. The label follows the key window, so it stays in
    // sight when the app shows another.
    window = NotificationCenter.default.publisher(for: UIWindow.didBecomeKeyNotification)
      .compactMap { $0.object as? UIWindow }
      .removeDuplicates()
      .combineLatest(access.map { "\($0)" }.removeDuplicates())
      .receive(on: DispatchQueue.main)
      .sink { [weak self] window, access in
        MainActor.assumeIsolated { self?.show(access, in: window) }
      }
  }

  // MARK: - Private

  private var window: AnyCancellable?
  @MainActor private var label: AccessLabel?

  @MainActor
  private func show(_ access: String, in window: UIWindow) {
    let label = label ?? AccessLabel()
    self.label = label
    if label.superview !== window { label.stand(in: window) }
    label.text = " \(access) "
    label.accessibilityValue = access
  }
}

private final class AccessLabel: UILabel {

  func stand(in window: UIWindow) {
    font = .monospacedSystemFont(ofSize: 10, weight: .medium)
    textColor = .white
    backgroundColor = UIColor.black.withAlphaComponent(0.6)
    isAccessibilityElement = true
    accessibilityIdentifier = PremiumIdentifier.access
    accessibilityLabel = "Premium access"
    // Over the root view and whatever is presented over it later.
    layer.zPosition = .greatestFiniteMagnitude
    translatesAutoresizingMaskIntoConstraints = false
    window.addSubview(self)
    NSLayoutConstraint.activate([
      leadingAnchor.constraint(equalTo: window.safeAreaLayoutGuide.leadingAnchor, constant: 4),
      bottomAnchor.constraint(equalTo: window.safeAreaLayoutGuide.bottomAnchor, constant: -2),
    ])
  }
}
#endif
