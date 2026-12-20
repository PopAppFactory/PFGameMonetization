// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import SpriteKit
import UIKit

/// The playground's textures, from its asset catalog. `draw-textures.swift` draws them.
@MainActor
final class PlaygroundTextures {

  init(bundle: Bundle = .main) {
    self.bundle = bundle
  }

  /// The texture of an image in the catalog, at its own size.
  func texture(_ name: String) -> SKTexture {
    if let texture = plain[name] { return texture }
    let texture = SKTexture(image: image(name))
    plain[name] = texture
    return texture
  }

  /// An image stretched to `size` with its corners of `caps` points kept, drawn once per size.
  func stretched(_ name: String, to size: CGSize, caps: CGFloat) -> SKTexture {
    let key = "\(name)-\(size.width)x\(size.height)"
    if let texture = stretchedTextures[key] { return texture }
    let insets = UIEdgeInsets(top: caps, left: caps, bottom: caps, right: caps)
    let resizable = image(name).resizableImage(withCapInsets: insets, resizingMode: .stretch)
    let format = UIGraphicsImageRendererFormat.preferred()
    format.opaque = false
    let drawn = UIGraphicsImageRenderer(size: size, format: format).image { _ in
      resizable.draw(in: CGRect(origin: .zero, size: size))
    }
    let texture = SKTexture(image: drawn)
    stretchedTextures[key] = texture
    return texture
  }

  /// Drops the stretched textures.
  func releaseStretched() {
    stretchedTextures = [:]
  }

  // MARK: - Private

  private let bundle: Bundle
  private var plain: [String: SKTexture] = [:]
  private var stretchedTextures: [String: SKTexture] = [:]

  private func image(_ name: String) -> UIImage {
    UIImage(named: name, in: bundle, compatibleWith: nil) ?? UIImage()
  }
}
