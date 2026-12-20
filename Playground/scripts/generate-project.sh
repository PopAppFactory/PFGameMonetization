#!/usr/bin/env bash
# Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
# Proprietary; see LICENSE in the repository root.
#
# Writes Playground.xcodeproj from project.yml with XcodeGen, then gives it the package's own
# Package.resolved: the playground pins the same packages, and Xcode writes no lockfile for a
# generated project. Set XCODEGEN to use an XcodeGen that is not on the PATH.
set -euo pipefail
cd "$(dirname "$0")/.."

"${XCODEGEN:-xcodegen}" generate --quiet
lockfiles=Playground.xcodeproj/project.xcworkspace/xcshareddata/swiftpm
mkdir -p "$lockfiles"
cp ../Package.resolved "$lockfiles/Package.resolved"
echo "OK: Playground.xcodeproj written, pinned to ../Package.resolved"
