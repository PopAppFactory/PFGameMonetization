// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationSpriteKitRIBs
import PFGameMonetizationTesting
import SpriteKit
import XCTest

@MainActor
final class PremiumFlowNodeTests: XCTestCase {

  func testShowingACardReplacesTheOneThatIsUp() {
    let flow = PremiumFlowNode(skin: PlainPremiumSkin(), isRightToLeft: false)
    flow.layout(with: TestScreen.iPhone.metrics)
    flow.show(card(.start))
    let first = flow.cardNode
    flow.show(card(.pending))
    XCTAssertNil(first?.parent)
    XCTAssertEqual(flow.cardNode?.content.kind, .pending)
    var hidden = false
    flow.hideCard { hidden = true }
    XCTAssertTrue(hidden)
    XCTAssertNil(flow.cardNode)
    XCTAssertTrue(flow.children.isEmpty)
  }

  func testACardShownBeforeTheFirstLayoutSlidesUpOnIt() {
    let flow = PremiumFlowNode(skin: PlainPremiumSkin(), isRightToLeft: false)
    flow.show(card(.start))
    XCTAssertEqual(flow.cardNode?.isShown, false)
    flow.layout(with: TestScreen.iPhone.metrics)
    XCTAssertEqual(flow.cardNode?.isShown, true)
    XCTAssertEqual(flow.cardNode?.card.position, flow.cardNode?.cardCentre)
  }

  // MARK: - Private

  private func card(_ kind: PremiumCard.Kind) -> PremiumCard {
    PremiumCard.make(
      kind,
      texts: PremiumTexts(provider: PremiumTextProviderStub()),
      prices: nil,
      links: PremiumLinks(privacy: nil, terms: nil))
  }
}
