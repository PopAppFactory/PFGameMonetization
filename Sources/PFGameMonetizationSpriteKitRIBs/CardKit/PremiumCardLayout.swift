// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import CoreGraphics

/// The cards' sizes on a scene, picked by the scene's shorter side. An app's skin returns an
/// adjusted copy for a screen it lays out its own way.
///
/// | shorter side | card | title (size / line) | paragraph | terms and links |
/// | --- | --- | --- | --- | --- |
/// | 1024 or more | 954 | 52 / 62 | 28 / 36 | 20 |
/// | 820 or more | 826 | 46 / 54 | 24 / 32 | 18 |
/// | above 700 | 794 | 44 / 52 | 24 / 28 | 18 |
/// | above 520 | 760 | 40 / 46 | 22 / 28 | 16 |
/// | 520 or less | 620 | 27 / 31 | 15 / 19 | 13 |
/// | a safe area 520 wide or less | all of it | 27 / 32 | 17 / 22 | 14 |
///
/// No card is wider than the safe area less 17 points a side, and every control is at least 44
/// points tall. A card taller than the safe area allows is laid out again on `scaled(by:)`.
public struct PremiumCardLayout: Equatable {

  public enum SizeClass: CaseIterable, Sendable {
    /// A shorter side of 1024 points or more: the 13-inch iPad.
    case large
    /// 820 or more: the 11-inch iPad.
    case medium
    /// Above 700: the iPad mini.
    case mini
    /// Above 520: a short tablet screen, such as the iPhone Duo open.
    case short
    /// 520 or less: every iPhone.
    case compact

    public init(shorterSide: CGFloat) {
      switch shorterSide {
      case 1024...: self = .large
      case 820...: self = .medium
      case 700.000_001...: self = .mini
      case 520.000_001...: self = .short
      default: self = .compact
      }
    }
  }

  /// A control's least height, and a link's least target.
  public static let minimumTarget: CGFloat = 44
  /// The card's least distance from the safe area's sides.
  public static let sideMargin: CGFloat = 17
  /// The widest safe area whose card is narrow.
  public static let narrowWidth: CGFloat = 520
  /// The smallest type of links that stay on one line.
  public static let smallestLink: CGFloat = 11

  public var sizeClass: SizeClass
  public var cardWidth: CGFloat
  /// The card's greatest height: the safe area's, less a margin above and below.
  public var maximumHeight: CGFloat
  public var cornerRadius: CGFloat
  public var padding: CGFloat
  public var closeSide: CGFloat
  public var closeInset: CGFloat
  public var artHeight: CGFloat
  public var artToTitle: CGFloat
  public var titleSize: CGFloat
  public var titleLineHeight: CGFloat
  public var titleToText: CGFloat
  public var textSize: CGFloat
  public var textLineHeight: CGFloat
  public var textToButtons: CGFloat
  public var buttonHeight: CGFloat
  public var buttonTitleSize: CGFloat
  public var buttonGap: CGFloat
  public var buttonsWidth: CGFloat
  public var buttonCornerRadius: CGFloat
  /// Between a button and its terms.
  public var termsGap: CGFloat
  /// The terms' and the links' size.
  public var termsSize: CGFloat
  public var buttonsToLinks: CGFloat
  /// Whether a column of buttons, the Premium card's, stands side by side instead.
  public var columnStandsInARow: Bool
  /// Whether the card is narrow with height to spare, as on an iPhone held upright. Its two plans
  /// then stand one under the other on every card, and the links share their line in equal parts.
  public var isNarrow: Bool
  /// Whether a title under art is as wide as the paragraph: it stands below the close icon. On a
  /// narrow card it is; on a wide one, when a skin says so. Any other title clears the icon.
  public var isTitleUnderArtWide: Bool
  /// Whether the links of a narrow card stay on one line, with a dot between two, as on a wide card:
  /// their type shrinks until the line is as wide as the buttons, and no further than `smallestLink`.
  /// Where even that runs off the card, they share the line in equal parts.
  public var linksStayOnOneLine: Bool
  /// The height of every card, where an app's cards are all as large as its own popups; nil for a card
  /// as tall as what is on it. The title then stands at the top of the card, the links at its bottom,
  /// and the buttons between them. On a card without links everything stands together in the middle.
  /// The type shrinks until it all has room.
  public var height: CGFloat?
  /// The room under the links, where it is not `padding`. A link's target is taller than its text, so
  /// the text stands higher than a button would.
  public var paddingUnderLinks: CGFloat?
  /// Between the paragraph and the button of a card without links, where it is not `textToButtons`. On a
  /// card of a fixed height such a card has more room.
  public var textToButtonWithoutLinks: CGFloat?
  /// Whether a card's only button is as wide as `buttonsWidth`. By default its title says how wide.
  public var isSingleButtonWide: Bool

  /// The standard layout for a scene.
  public static func standard(for metrics: PremiumSceneMetrics) -> PremiumCardLayout {
    standard(shorterSide: metrics.shorterSide, safeArea: metrics.safeArea.size)
  }

  /// The standard layout for a scene whose shorter side is `shorterSide`, in a safe area of
  /// `safeArea`.
  public static func standard(shorterSide: CGFloat, safeArea: CGSize) -> PremiumCardLayout {
    let sizeClass = SizeClass(shorterSide: shorterSide)
    func pick(_ large: CGFloat, _ medium: CGFloat, _ mini: CGFloat, _ short: CGFloat, _ compact: CGFloat) -> CGFloat {
      switch sizeClass {
      case .large: large
      case .medium: medium
      case .mini: mini
      case .short: short
      case .compact: compact
      }
    }
    let cardWidth = min(pick(954, 826, 794, 760, 620), safeArea.width - sideMargin * 2)
    let padding = pick(48, 40, 36, 28, 18)
    let layout = PremiumCardLayout(
      sizeClass: sizeClass,
      cardWidth: cardWidth,
      maximumHeight: safeArea.height - pick(24, 24, 16, 16, 8) * 2,
      cornerRadius: 16,
      padding: padding,
      closeSide: max(minimumTarget, pick(60, 56, 56, 56, 44)),
      closeInset: pick(24, 20, 20, 16, 6),
      artHeight: pick(104, 96, 88, 72, 52),
      artToTitle: pick(12, 8, 9, 6, 4),
      titleSize: pick(52, 46, 44, 40, 27),
      titleLineHeight: pick(62, 54, 52, 46, 31),
      titleToText: pick(20, 20, 20, 12, 6),
      textSize: pick(28, 24, 24, 22, 15),
      textLineHeight: pick(36, 32, 28, 28, 19),
      textToButtons: pick(40, 36, 32, 24, 12),
      buttonHeight: max(minimumTarget, pick(76, 68, 68, 60, 46)),
      buttonTitleSize: pick(28, 24, 24, 22, 17),
      buttonGap: pick(24, 20, 20, 14, 10),
      buttonsWidth: min(pick(736, 660, 628, 600, 572), cardWidth - padding * 2),
      buttonCornerRadius: pick(12, 12, 12, 10, 8),
      termsGap: pick(6, 6, 6, 4, 3),
      termsSize: pick(20, 18, 18, 16, 13),
      buttonsToLinks: pick(40, 32, 32, 20, 8),
      columnStandsInARow: shorterSide <= 700,
      isNarrow: false,
      isTitleUnderArtWide: false,
      linksStayOnOneLine: false,
      height: nil,
      paddingUnderLinks: nil,
      textToButtonWithoutLinks: nil,
      isSingleButtonWide: false)
    return sizeClass == .compact && safeArea.width <= narrowWidth ? layout.narrowed : layout
  }

  /// A phone's card on a screen held upright: the art and the type grow into the height.
  private var narrowed: PremiumCardLayout {
    var layout = self
    layout.isNarrow = true
    layout.isTitleUnderArtWide = true
    layout.columnStandsInARow = false
    layout.padding = 20
    layout.artHeight = 84
    layout.artToTitle = 10
    layout.titleLineHeight = 32
    layout.titleToText = 10
    layout.textSize = 17
    layout.textLineHeight = 22
    layout.textToButtons = 20
    layout.buttonHeight = 52
    layout.buttonTitleSize = 19
    layout.buttonGap = 16
    layout.buttonsWidth = cardWidth - layout.padding * 2
    layout.buttonCornerRadius = 10
    layout.termsGap = 5
    layout.termsSize = 14
    layout.buttonsToLinks = 14
    return layout
  }

  /// The same card with its type and gaps multiplied by `factor`, its width kept, and no control
  /// under 44 points.
  public func scaled(by factor: CGFloat) -> PremiumCardLayout {
    var layout = self
    for keyPath: WritableKeyPath<PremiumCardLayout, CGFloat> in [
      \.padding, \.artHeight, \.artToTitle, \.titleSize, \.titleLineHeight, \.titleToText, \.textSize,
      \.textLineHeight, \.textToButtons, \.buttonTitleSize, \.buttonGap, \.termsGap, \.termsSize,
      \.buttonsToLinks,
    ] {
      layout[keyPath: keyPath] *= factor
    }
    layout.buttonHeight = max(Self.minimumTarget, buttonHeight * factor)
    layout.paddingUnderLinks = paddingUnderLinks.map { $0 * factor }
    layout.textToButtonWithoutLinks = textToButtonWithoutLinks.map { $0 * factor }
    return layout
  }

  /// The height every card has: `height`, as far as the safe area has room for it.
  var fixedHeight: CGFloat? { height.map { min($0, maximumHeight) } }
  /// The title's width: clear of the close icon on either side.
  public var titleWidth: CGFloat { cardWidth - padding * 2 - closeSide * 2 }
  /// The paragraph's width.
  public var textWidth: CGFloat { cardWidth - padding * 2 }
  public var termsLineHeight: CGFloat { (termsSize * 1.3).rounded(.up) }
  /// Between two links, either side of the dot.
  public var linkGap: CGFloat { termsSize * (isNarrow ? 0.3 : 0.9) }
  /// A line of links, and each link's target.
  public var linkLineHeight: CGFloat { max(Self.minimumTarget, termsSize * 1.4) }
  /// The room either side of a button's title.
  public var buttonSidePadding: CGFloat { buttonHeight * 0.32 }
}
