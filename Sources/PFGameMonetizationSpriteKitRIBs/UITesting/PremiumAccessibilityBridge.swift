// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import ModaalSpriteKitSupport
import SpriteKit
import UIKit

/// Shows a SpriteKit view's named nodes to UI tests. SpriteKit lists its nodes to XCUITest with
/// no identifier, save a `Button`'s, and lists no subview of the view. The bridge hides that list
/// and lays a clear view over the SpriteKit view, in a container that holds it, such as its
/// window. Each time it is asked, the clear view lists one accessibility element for each visible
/// node whose name starts with one of `prefixes`.
///
/// Each element's identifier is the node's name. Its label is the node's `accessibilityLabel`,
/// or a label node's text, plain or attributed; its value is the node's `accessibilityValue`. A `Button` is a button,
/// and not enabled while it is disabled. A card's frame is the card's, not its wash's.
///
/// Only nodes on the screen are listed: a card slid away under a gate is not. The overlay takes no
/// touch: a test's tap reaches the scene below. In a DEBUG build only; an
/// app installs it when `PremiumPilot.exposesNodesToUITests` says so.
@MainActor
public final class PremiumAccessibilityBridge {

  /// The names the package gives its nodes start with this.
  public nonisolated static let packagePrefix = "premium."

  /// The clear view over the SpriteKit view.
  public let overlay: UIView

  /// Lays the overlay over `view`, on top of `container`, which holds the view: an app whose root
  /// view is the SpriteKit view passes its window. The overlay lists the nodes whose names start
  /// with one of `prefixes`, and the view's own elements are hidden.
  public init(view: SKView, container: UIView, prefixes: [String] = [PremiumAccessibilityBridge.packagePrefix]) {
    let overlay = Overlay(view: view, prefixes: prefixes)
    overlay.frame = container.bounds
    overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.accessibilityElementsHidden = true
    container.addSubview(overlay)
    self.overlay = overlay
  }

  /// The elements as the overlay lists them now.
  public var elements: [UIAccessibilityElement] {
    (overlay as? Overlay)?.currentElements() ?? []
  }

  // MARK: - Private

  private final class Overlay: UIView {

    init(view: SKView, prefixes: [String]) {
      self.view = view
      self.prefixes = prefixes
      super.init(frame: .zero)
      isUserInteractionEnabled = false
      backgroundColor = .clear
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      fatalError("init(coder:) has not been implemented")
    }

    override var isAccessibilityElement: Bool {
      get { false }
      set {}
    }

    override var accessibilityElements: [Any]? {
      get { currentElements() }
      set {}
    }

    /// The elements for the scene as it stands. A node keeps its element from one call to the
    /// next: the accessibility system holds the elements it is given weakly.
    func currentElements() -> [UIAccessibilityElement] {
      guard let view, let scene = view.scene else {
        elementsByNode = [:]
        return []
      }
      var elements: [UIAccessibilityElement] = []
      var kept: [ObjectIdentifier: UIAccessibilityElement] = [:]
      collect(from: scene, in: scene, into: &elements, kept: &kept)
      elementsByNode = kept
      return elements
    }

    // MARK: - Private

    private weak var view: SKView?
    private let prefixes: [String]
    private var elementsByNode: [ObjectIdentifier: UIAccessibilityElement] = [:]

    /// Walks the tree in drawing order, skipping hidden branches and nodes off the screen.
    private func collect(
      from node: SKNode, in scene: SKScene, into elements: inout [UIAccessibilityElement],
      kept: inout [ObjectIdentifier: UIAccessibilityElement]
    ) {
      for child in node.children where !child.isHidden && child.alpha > 0 {
        if let name = child.name, prefixes.contains(where: name.hasPrefix),
           let frame = frame(of: child, in: scene) {
          let key = ObjectIdentifier(child)
          let element = elementsByNode[key] ?? UIAccessibilityElement(accessibilityContainer: self)
          update(element, for: child, named: name, frame: frame)
          kept[key] = element
          elements.append(element)
        }
        collect(from: child, in: scene, into: &elements, kept: &kept)
      }
    }

    private func update(_ element: UIAccessibilityElement, for node: SKNode, named name: String, frame: CGRect) {
      element.accessibilityIdentifier = name
      let label = node as? SKLabelNode
      element.accessibilityLabel = node.accessibilityLabel ?? label?.text ?? label?.attributedText?.string
      element.accessibilityValue = node.accessibilityValue
      element.accessibilityFrameInContainerSpace = frame
      if let button = node as? Button {
        element.accessibilityTraits = button.isEnabled ? .button : [.button, .notEnabled]
      } else if node is SKLabelNode {
        element.accessibilityTraits = .staticText
      } else {
        element.accessibilityTraits = .none
      }
    }

    /// The node's frame in the overlay.
    private func frame(of node: SKNode, in scene: SKScene) -> CGRect? {
      guard let view else { return nil }
      let local: CGRect
      if let host = node as? PremiumPopoverHost {
        guard host.cardSize != .zero else { return nil }
        local = CGRect(
          x: host.card.position.x - host.cardSize.width / 2, y: host.card.position.y - host.cardSize.height / 2,
          width: host.cardSize.width, height: host.cardSize.height)
      } else if let parent = node.parent {
        let inParent = node.calculateAccumulatedFrame()
        let a = parent.convert(CGPoint(x: inParent.minX, y: inParent.minY), to: node)
        let b = parent.convert(CGPoint(x: inParent.maxX, y: inParent.maxY), to: node)
        local = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
      } else {
        return nil
      }
      let a = scene.convertPoint(toView: node.convert(CGPoint(x: local.minX, y: local.minY), to: scene))
      let b = scene.convertPoint(toView: node.convert(CGPoint(x: local.maxX, y: local.maxY), to: scene))
      let inView = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
      // A card slid off the screen, under a gate, lists nothing.
      guard !inView.isEmpty, inView.intersects(view.bounds) else { return nil }
      return view.convert(inView, to: self)
    }
  }
}
#endif
