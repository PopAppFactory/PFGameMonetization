// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Dispatch

/// Runs `body` on the main actor, which the caller is already on: a RIB's builder, interactor and
/// router run on the main thread, as SpriteKit's nodes do, but their base classes carry no actor.
/// Stops the app when called off the main thread. Unlike `MainActor.assumeIsolated`, it runs on
/// iOS 16 and returns any value.
func onMain<T>(_ body: @MainActor () throws -> T) rethrows -> T {
  dispatchPrecondition(condition: .onQueue(.main))
  return try withoutActuallyEscaping(body) { body in
    try unsafeBitCast(body, to: (() throws -> T).self)()
  }
}
