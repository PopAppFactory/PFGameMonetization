// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

  var window: UIWindow?
  private var rootRouter: RootRouting?

  func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
    guard let scene = scene as? UIWindowScene, !Self.isUnitTesting else { return }
    let window = UIWindow(windowScene: scene)
    let router = RootBuilder().build()
    self.window = window
    rootRouter = router
    router.launch(from: window)
  }

  /// A unit test runs in the app as its host, without its screens.
  private static var isUnitTesting: Bool {
    ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
  }
}
