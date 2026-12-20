// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PFGameMonetizationSpriteKitRIBs
import XCTest

final class ExportsTests: XCTestCase {

  func testTheLayerExportsTheCore() {
    XCTAssertNotNil(Bundle.premiumCore.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
  }
}
