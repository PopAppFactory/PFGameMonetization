// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Foundation

public extension Bundle {
  /// The bundle of the core's resources: `Premium.xcstrings`, compiled to one `.lproj` per
  /// language, and `PrivacyInfo.xcprivacy`.
  static var premiumCore: Bundle { .module }
}
