// swift-tools-version:5.9

// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import PackageDescription

let strictConcurrency: [SwiftSetting] = [.enableExperimentalFeature("StrictConcurrency")]

let package = Package(
  name: "PFGameMonetization",
  defaultLocalization: "en",
  platforms: [
    .iOS(.v16)
  ],
  products: [
    .library(name: "PFGameMonetizationCore", targets: ["PFGameMonetizationCore"]),
    .library(name: "PFGameMonetizationSpriteKitRIBs", targets: ["PFGameMonetizationSpriteKitRIBs"]),
    .library(name: "PFGameMonetizationCoreTesting", targets: ["PFGameMonetizationCoreTesting"]),
    .library(name: "PFGameMonetizationTesting", targets: ["PFGameMonetizationTesting"]),
  ],
  dependencies: [
    // The apps' own rules for these packages, so that linking this one narrows nothing.
    // `.upToNextMinor` for the 0.x foundation packages: SwiftPM reads `from: "0.1.0"` as
    // `0.1.0 ..< 1.0.0`, which would accept a breaking 0.2.0.
    .package(url: "https://github.com/modaal-agent/CombineRIBs.git", from: "2.2.0"),
    .package(
      url: "https://github.com/modaal-agent/modaal-foundation-core.git",
      .upToNextMinor(from: "0.1.1")),
    .package(
      url: "https://github.com/modaal-agent/modaal-foundation-spritekit.git",
      .upToNextMinor(from: "0.1.4")),
    .package(url: "https://github.com/pointfreeco/combine-schedulers", from: "1.2.0"),
    .package(url: "https://github.com/liamnichols/xcstrings-tool-plugin.git", from: "1.2.0"),
  ],
  targets: [
    .target(
      name: "PFGameMonetizationCore",
      dependencies: [
        .product(name: "CombineSchedulers", package: "combine-schedulers"),
      ],
      resources: [
        .process("Resources/Premium.xcstrings"),
        .copy("Resources/PrivacyInfo.xcprivacy"),
      ],
      swiftSettings: strictConcurrency,
      plugins: [
        .plugin(name: "XCStringsToolPlugin", package: "xcstrings-tool-plugin"),
      ]
    ),
    .target(
      name: "PFGameMonetizationSpriteKitRIBs",
      dependencies: [
        .target(name: "PFGameMonetizationCore"),
        .product(name: "CombineRIBs", package: "CombineRIBs"),
        .product(name: "ModaalSupport", package: "modaal-foundation-core"),
        .product(name: "ModaalSpriteKitRIBs", package: "modaal-foundation-spritekit"),
        .product(name: "ModaalSpriteKitSupport", package: "modaal-foundation-spritekit"),
        .product(name: "ModaalSpriteKitUtils", package: "modaal-foundation-spritekit"),
      ],
      swiftSettings: strictConcurrency
    ),
    .target(
      name: "PFGameMonetizationCoreTesting",
      dependencies: [
        .target(name: "PFGameMonetizationCore"),
      ],
      swiftSettings: strictConcurrency
    ),
    .target(
      name: "PFGameMonetizationTesting",
      dependencies: [
        .target(name: "PFGameMonetizationCoreTesting"),
        .target(name: "PFGameMonetizationSpriteKitRIBs"),
        .product(name: "CombineRIBs", package: "CombineRIBs"),
        .product(name: "ModaalSpriteKitRIBs", package: "modaal-foundation-spritekit"),
      ],
      swiftSettings: strictConcurrency
    ),
    .testTarget(
      name: "PFGameMonetizationCoreTests",
      dependencies: [
        .target(name: "PFGameMonetizationCore"),
        .target(name: "PFGameMonetizationCoreTesting"),
        .product(name: "CombineSchedulers", package: "combine-schedulers"),
      ],
      swiftSettings: strictConcurrency
    ),
    .testTarget(
      name: "PFGameMonetizationSpriteKitRIBsTests",
      dependencies: [
        .target(name: "PFGameMonetizationSpriteKitRIBs"),
        .target(name: "PFGameMonetizationTesting"),
        .product(name: "CombineRIBs", package: "CombineRIBs"),
        .product(name: "CombineSchedulers", package: "combine-schedulers"),
        .product(name: "ModaalSpriteKitRIBs", package: "modaal-foundation-spritekit"),
        .product(name: "ModaalSpriteKitSupport", package: "modaal-foundation-spritekit"),
        .product(name: "ModaalSpriteKitUtils", package: "modaal-foundation-spritekit"),
      ],
      swiftSettings: strictConcurrency
    ),
  ]
)
