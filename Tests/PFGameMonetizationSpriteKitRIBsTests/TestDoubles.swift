// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation
import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import UIKit

/// The plain skin, counting what the flow asks of it.
@MainActor
final class SkinSpy: PlainPremiumSkin {
  var prepares = 0
  var releases = 0
  var sounds = 0
  var artShown = true
  var covered: [CGRect] = []

  override func prepare() { prepares += 1 }
  override func release() { releases += 1; super.release() }
  override func playButtonSound() { sounds += 1 }
  override func art(height: CGFloat) -> SKNode? {
    artShown ? SKSpriteNode(color: .orange, size: CGSize(width: height, height: height)) : nil
  }
  override func coveredRegions(in scene: SKScene) -> [CGRect] { covered }
}

/// Screens the cards are laid out on, in points, landscape unless named so.
enum TestScreen: CaseIterable {
  case iPad13, iPad11, iPadMini, shortTablet, iPhoneProMax, iPhone, iPhoneSE, iPhonePortrait, iPhoneSEPortrait

  /// Whether the screen is a phone held upright, whose cards are narrow.
  var isUpright: Bool { self == .iPhonePortrait || self == .iPhoneSEPortrait }

  var metrics: PremiumSceneMetrics {
    switch self {
    case .iPad13: Self.metrics(1376, 1032, UIEdgeInsets(top: 0, left: 0, bottom: 20, right: 0))
    case .iPad11: Self.metrics(1210, 834, UIEdgeInsets(top: 0, left: 0, bottom: 20, right: 0))
    case .iPadMini: Self.metrics(1133, 744, UIEdgeInsets(top: 0, left: 0, bottom: 20, right: 0))
    case .shortTablet: Self.metrics(1000, 600, UIEdgeInsets(top: 0, left: 0, bottom: 20, right: 0))
    case .iPhoneProMax: Self.metrics(956, 440, UIEdgeInsets(top: 0, left: 62, bottom: 21, right: 62))
    case .iPhone: Self.metrics(874, 402, UIEdgeInsets(top: 0, left: 62, bottom: 21, right: 62))
    case .iPhoneSE: Self.metrics(667, 375, .zero)
    case .iPhonePortrait: Self.metrics(402, 874, UIEdgeInsets(top: 62, left: 0, bottom: 34, right: 0))
    case .iPhoneSEPortrait: Self.metrics(375, 667, .zero)
    }
  }

  private static func metrics(_ width: CGFloat, _ height: CGFloat, _ insets: UIEdgeInsets) -> PremiumSceneMetrics {
    let frame = CGRect(x: 0, y: 0, width: width, height: height)
    let safe = CGRect(
      x: insets.left, y: insets.bottom,
      width: width - insets.left - insets.right, height: height - insets.top - insets.bottom)
    return PremiumSceneMetrics(sceneSize: frame.size, safeArea: safe)
  }
}

extension SKNode {
  /// A node's rect of `size`, centred on it, in `ancestor`'s coordinates.
  func rect(size: CGSize, in ancestor: SKNode) -> CGRect {
    let centre = convert(CGPoint.zero, to: ancestor)
    return CGRect(x: centre.x - size.width / 2, y: centre.y - size.height / 2, width: size.width, height: size.height)
  }
}
