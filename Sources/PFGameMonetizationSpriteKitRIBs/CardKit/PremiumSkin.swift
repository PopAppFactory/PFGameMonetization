// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import ModaalSpriteKitSupport
import SpriteKit
import UIKit

/// The kinds of text on a card.
public enum PremiumTextRole: CaseIterable, Sendable {
  case title
  /// The card's paragraph.
  case text
  /// The line of terms under a button.
  case terms
  /// The privacy policy, the terms and Restore.
  case link
  /// A button's title.
  case button
}

/// How the texts of a role are set, besides their font, size and colour.
public struct PremiumTextStyle: Equatable, Sendable {
  /// The space after each letter, in parts of the type's size. A right-to-left text takes none: its
  /// letters join.
  public var tracking: CGFloat
  /// Whether the text is drawn in capitals. VoiceOver reads it as it is written.
  public var isCapitals: Bool
  public var isUnderlined: Bool

  public init(tracking: CGFloat = 0, isCapitals: Bool = false, isUnderlined: Bool = false) {
    self.tracking = tracking
    self.isCapitals = isCapitals
    self.isUnderlined = isUnderlined
  }

  /// The text as it is written.
  public static let plain = PremiumTextStyle()
}

/// One line of a title that a skin letters itself.
public struct PremiumTitleLine {
  public var text: String
  public var font: UIFont
  public var color: UIColor
  public var style: PremiumTextStyle
  public var lineHeight: CGFloat

  public init(text: String, font: UIFont, color: UIColor, style: PremiumTextStyle = .plain, lineHeight: CGFloat) {
    self.text = text
    self.font = font
    self.color = color
    self.style = style
    self.lineHeight = lineHeight
  }
}

/// The cards' look and sound, which each app gives: the card, the buttons, the close icon, the
/// art over the title, the type and its colours, the wash behind the card, the activity indicator,
/// the buttons' sound, and the layout. `PlainPremiumSkin` draws a plain one; an app subclasses it,
/// or writes its own from its textures. SpriteKit calls it on the main thread.
public protocol PremiumSkin: AnyObject {
  /// The card's sizes on a scene, whose safe area is `cardArea(on:)`'s. The default is
  /// `PremiumCardLayout.standard(for:)`.
  func layout(for metrics: PremiumSceneMetrics) -> PremiumCardLayout
  /// The area of a scene the cards, an app's own popups and the wait stand in the middle of. The
  /// default is the safe area; an app that draws a frame of its own returns what the frame leaves.
  func cardArea(on metrics: PremiumSceneMetrics) -> CGRect
  /// Regions of `scene` the cards keep off, in the scene's coordinates. The default is none.
  func coveredRegions(in scene: SKScene) -> [CGRect]
  /// The card behind the texts, centred on its origin.
  func cardBackground(size: CGSize, cornerRadius: CGFloat) -> SKNode
  func buttonTexture(size: CGSize, cornerRadius: CGFloat, pressed: Bool) -> SKTexture
  func closeIconTexture(side: CGFloat, pressed: Bool) -> SKTexture
  /// The app's art over the title, `height` tall and centred on its origin; nil for none. Art that
  /// would run under the close icon is asked for again, lower.
  func art(height: CGFloat) -> SKNode?
  /// The art of one card. The default is `art(height:)` on a card that `showsArt`, and none on the
  /// pending and the offline card. A skin can give these two, or any card, a picture of its own.
  func art(for card: PremiumCard, height: CGFloat) -> SKNode?
  /// The title's lines, where the skin letters them itself, such as the app's name over a smaller line
  /// with what Premium gives. Each line stays whole: one that is wider than the card's room gets
  /// smaller. The app can end a line in the title's text with "\n", which VoiceOver reads as a space. The
  /// default is none: the kit sets the title in its role's type, in lines near one length.
  func titleLines(of card: PremiumCard, layout: PremiumCardLayout) -> [PremiumTitleLine]
  func font(for role: PremiumTextRole, size: CGFloat) -> UIFont
  /// Letter spacing, capitals and the underline. The default is `.plain`.
  func style(for role: PremiumTextRole) -> PremiumTextStyle
  func color(for role: PremiumTextRole) -> UIColor
  /// What dims the scene behind a card, centred on its origin.
  func wash(size: CGSize) -> SKNode
  /// What turns while Play waits for the download's record, centred on its origin.
  func activityIndicator(side: CGFloat) -> SKNode
  /// A button's or a link's sound.
  func playButtonSound()
  /// The flow opens: load what the cards need.
  func prepare()
  /// The flow closes: drop what `prepare()` loaded.
  func release()
}

public extension PremiumSkin {
  func layout(for metrics: PremiumSceneMetrics) -> PremiumCardLayout { .standard(for: metrics) }
  func cardArea(on metrics: PremiumSceneMetrics) -> CGRect { metrics.safeArea }
  func coveredRegions(in scene: SKScene) -> [CGRect] { [] }
  func art(height: CGFloat) -> SKNode? { nil }
  func art(for card: PremiumCard, height: CGFloat) -> SKNode? { card.showsArt ? art(height: height) : nil }
  func titleLines(of card: PremiumCard, layout: PremiumCardLayout) -> [PremiumTitleLine] { [] }
  func style(for role: PremiumTextRole) -> PremiumTextStyle { .plain }
  func playButtonSound() {}
  func prepare() {}
  func release() {}
}

/// A plain skin drawn in code: a white card, blue buttons with white titles, the system's rounded
/// font, and no art or sound. Subclass it to change any part.
@MainActor
open class PlainPremiumSkin: @preconcurrency PremiumSkin {

  public var cardColor: UIColor
  public var accentColor: UIColor
  public var textColor: UIColor
  public var washColor: UIColor

  public init(
    cardColor: UIColor = .white,
    accentColor: UIColor = UIColor(red: 0.12, green: 0.42, blue: 0.95, alpha: 1),
    textColor: UIColor = UIColor(white: 0.12, alpha: 1),
    washColor: UIColor = UIColor(white: 0, alpha: 0.45)
  ) {
    self.cardColor = cardColor
    self.accentColor = accentColor
    self.textColor = textColor
    self.washColor = washColor
  }

  open func layout(for metrics: PremiumSceneMetrics) -> PremiumCardLayout {
    .standard(for: metrics)
  }

  open func cardArea(on metrics: PremiumSceneMetrics) -> CGRect {
    metrics.safeArea
  }

  open func coveredRegions(in scene: SKScene) -> [CGRect] {
    []
  }

  open func cardBackground(size: CGSize, cornerRadius: CGFloat) -> SKNode {
    let side = cornerRadius * 2 + 2
    let texture = cached("card-\(cornerRadius)") {
      Self.texture(size: CGSize(width: side, height: side)) { rect in
        self.cardColor.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: cornerRadius).fill()
      }
    }
    let insets = UIEdgeInsets(top: cornerRadius, left: cornerRadius, bottom: cornerRadius, right: cornerRadius)
    return NineSliceNode(texture: texture, capInsets: insets, size: size)
  }

  open func buttonTexture(size: CGSize, cornerRadius: CGFloat, pressed: Bool) -> SKTexture {
    cached("button-\(size.width)x\(size.height)-\(cornerRadius)-\(pressed)") {
      Self.texture(size: size) { rect in
        let colour = pressed ? self.accentColor.withAlphaComponent(0.75) : self.accentColor
        colour.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: cornerRadius).fill()
      }
    }
  }

  open func closeIconTexture(side: CGFloat, pressed: Bool) -> SKTexture {
    cached("close-\(side)-\(pressed)") {
      Self.texture(size: CGSize(width: side, height: side)) { rect in
        let circle = rect.insetBy(dx: side * 0.12, dy: side * 0.12)
        UIColor(white: pressed ? 0.8 : 0.9, alpha: 1).setFill()
        UIBezierPath(ovalIn: circle).fill()
        let cross = UIBezierPath()
        let inset = side * 0.36
        cross.move(to: CGPoint(x: inset, y: inset))
        cross.addLine(to: CGPoint(x: side - inset, y: side - inset))
        cross.move(to: CGPoint(x: side - inset, y: inset))
        cross.addLine(to: CGPoint(x: inset, y: side - inset))
        cross.lineWidth = max(2, side * 0.06)
        cross.lineCapStyle = .round
        UIColor(white: 0.35, alpha: 1).setStroke()
        cross.stroke()
      }
    }
  }

  open func art(height: CGFloat) -> SKNode? {
    nil
  }

  open func art(for card: PremiumCard, height: CGFloat) -> SKNode? {
    card.showsArt ? art(height: height) : nil
  }

  open func titleLines(of card: PremiumCard, layout: PremiumCardLayout) -> [PremiumTitleLine] {
    []
  }

  open func font(for role: PremiumTextRole, size: CGFloat) -> UIFont {
    let weight: UIFont.Weight = switch role {
    case .title: .bold
    case .button: .semibold
    case .text, .terms: .regular
    case .link: .medium
    }
    let font = UIFont.systemFont(ofSize: size, weight: weight)
    guard let rounded = font.fontDescriptor.withDesign(.rounded) else { return font }
    return UIFont(descriptor: rounded, size: size)
  }

  open func style(for role: PremiumTextRole) -> PremiumTextStyle {
    .plain
  }

  open func color(for role: PremiumTextRole) -> UIColor {
    switch role {
    case .title, .text: textColor
    case .terms: textColor.withAlphaComponent(0.65)
    case .link: accentColor
    case .button: .white
    }
  }

  open func wash(size: CGSize) -> SKNode {
    SKSpriteNode(color: washColor, size: size)
  }

  open func activityIndicator(side: CGFloat) -> SKNode {
    let texture = cached("indicator-\(side)") {
      Self.texture(size: CGSize(width: side, height: side)) { rect in
        let path = UIBezierPath(
          arcCenter: CGPoint(x: rect.midX, y: rect.midY),
          radius: side * 0.4,
          startAngle: 0,
          endAngle: .pi * 1.5,
          clockwise: true)
        path.lineWidth = side * 0.1
        path.lineCapStyle = .round
        UIColor.white.setStroke()
        path.stroke()
      }
    }
    let node = SKSpriteNode(texture: texture, size: CGSize(width: side, height: side))
    node.run(.repeatForever(.rotate(byAngle: -.pi * 2, duration: 1)))
    return node
  }

  open func playButtonSound() {}

  open func prepare() {}

  /// Drops the drawn textures.
  open func release() {
    textures = [:]
  }

  // MARK: - Drawing

  /// A texture drawn with UIKit at the screen's scale, in a top-left origin.
  public static func texture(size: CGSize, draw: (CGRect) -> Void) -> SKTexture {
    let format = UIGraphicsImageRendererFormat.preferred()
    format.opaque = false
    let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
      draw(CGRect(origin: .zero, size: size))
    }
    return SKTexture(image: image)
  }

  // MARK: - Private

  private var textures: [String: SKTexture] = [:]

  private func cached(_ key: String, make: () -> SKTexture) -> SKTexture {
    if let texture = textures[key] { return texture }
    let texture = make()
    textures[key] = texture
    return texture
  }
}
