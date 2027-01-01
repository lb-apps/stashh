//
//  DesignSystem.swift
//  Stashh
//
//  The Discovery design system on iOS: the tokens of `web/lib/discovery/tokens/*.css` as Swift
//  values, with the system's own neutrals. Colour, type, shape, elevation and motion come from
//  here and nowhere else.
//
//  - One accent: cobalt carries every interactive element. Acid, magenta and yellow are art.
//  - System neutrals: backgrounds, greys and text are iOS's, so nothing tints the bright colours.
//    The web keeps its warm bone.
//  - Light only.
//

import SwiftUI
import UIKit

// MARK: - Color

private extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// `increased` is drawn while Increase Contrast is on.
    init(hex: UInt32, increased: UInt32) {
        let (normal, high) = (UIColor(Color(hex: hex)), UIColor(Color(hex: increased)))
        self.init(uiColor: UIColor { $0.accessibilityContrast == .high ? high : normal })
    }
}

enum AppColor {

    // MARK: Primitives

    static let cobalt50 = Color(hex: 0xEDF2FF)
    static let cobalt100 = Color(hex: 0xD9E4FF)
    static let cobalt300 = Color(hex: 0x7FA3FF)
    static let cobalt500 = Color(hex: 0x0138FF)
    static let cobalt600 = Color(hex: 0x012FD8)
    static let cobalt700 = Color(hex: 0x0125AC)

    static let white = Color(hex: 0xFFFFFF)
    /// Behind a photo looked at full screen.
    static let photoBackdrop = Color.black

    // MARK: Surfaces

    /// The page behind everything.
    static let surfacePage = Color(.systemGroupedBackground)
    /// Floating content: cards, sheets.
    static let surfaceCard = Color(.secondarySystemGroupedBackground)
    /// Recessed areas on white.
    static let surfaceSunken = Color(.tertiarySystemGroupedBackground)
    /// Shapes on the page: empty covers, skeletons, the cards at the back of a stack.
    static let fill = Color(.systemGray5)
    /// The same, a step darker: dashed outlines, cords, unchosen marks.
    static let fillStrong = Color(.systemGray4)

    // MARK: Text

    static let textPrimary = Color(.label)
    /// The system grey as "Increase Contrast" draws it, for everyone: `secondaryLabel` is under 4:1
    /// on white, this is over 4.5:1 on every surface.
    static let textSecondary = Color(hex: 0x6C6C70, increased: 0x3A3A3C)
    /// Marks beside text, never words.
    static let textTertiary = Color(.systemGray)
    static let textOnAccent = white
    static let textDanger = Color(hex: 0xA9302A, increased: 0x7A1C18)
    static let textOpen = Color(hex: 0x0E693F, increased: 0x07452A)
    /// On the closed sign, a darker grey than the page.
    static let textClosed = Color(hex: 0x515156, increased: 0x2C2C2E)

    // MARK: Interactive

    static let accent = Color(hex: 0x0138FF, increased: 0x0125AC)

    // MARK: Status

    static let openTint = Color(hex: 0xDFF7E5)
    static let star = Color(hex: 0xF5B301, increased: 0x8F5A00)
    /// Something chosen among others, as a set filter: lighter than a button, so the two are not mixed up.
    static let selection = Color(hex: 0xD9E4FF, increased: 0x9DB8FF)
    /// Beside multicolour symbols, which are drawn in the system's colours.
    static let money = Color(.systemGreen)

    // MARK: Art only — stickers and objects, never controls

    static let acid = Color(hex: 0xC6FF3D)
    static let magenta = Color(hex: 0xFF2D9B)
    static let yellow = Color(hex: 0xFFE01B)

    // MARK: Category pins

    /// White symbols lie on these; the increased ones are at least 4.5:1 with them.
    static func pin(_ category: PlaceCategory) -> Color {
        switch category {
        case .coffee: Color(hex: 0xA8541B, increased: 0x7D3C11)
        case .food: Color(hex: 0xE4572E, increased: 0xB0360F)
        case .bar: Color(hex: 0x7A2FF2, increased: 0x5A17C4)
        case .rooftop: Color(hex: 0x0EA5E9, increased: 0x056A99)
        case .sweets: Color(hex: 0xFF2D9B, increased: 0xC20A6C)
        case .bakery: Color(hex: 0xC98A00, increased: 0x855B00)
        case .wine: Color(hex: 0x8E2A4A, increased: 0x6B1A34)
        case .park: Color(hex: 0x2E9E5B, increased: 0x1B6E3C)
        case .view: Color(hex: 0x4B7BA8, increased: 0x325A80)
        case .market: Color(hex: 0x6E7B2E, increased: 0x525D1E)
        case .other: cobalt500
        }
    }
}

// MARK: - Gradient

enum AppGradient {

    /// The glossy cobalt of primary buttons and brand mode.
    static let cobalt = diagonal([
        .init(color: Color(hex: 0x2E7BFF), location: 0),
        .init(color: AppColor.cobalt500, location: 0.46),
        .init(color: Color(hex: 0x2A20E6), location: 1),
    ])

    static let cobaltPressed = diagonal([
        .init(color: Color(hex: 0x1E63E6), location: 0),
        .init(color: AppColor.cobalt600, location: 0.46),
        .init(color: Color(hex: 0x1F17C4), location: 1),
    ])

    /// Faces of the open and closed hanging signs.
    static let openSign = LinearGradient(
        colors: [Color(hex: 0xE8FFE9), Color(hex: 0xBEF3C8), Color(hex: 0x9FE7B0)],
        startPoint: .top, endPoint: .bottom
    )
    static let closedSign = LinearGradient(
        colors: [Color(.systemGray6), Color(.systemGray5), Color(.systemGray4)],
        startPoint: .top, endPoint: .bottom
    )

    /// Stands in for a missing photo, and shows while one loads.
    static func category(_ category: PlaceCategory) -> LinearGradient {
        let color = AppColor.pin(category)
        return diagonal([
            .init(color: color.mix(with: AppColor.white, by: 0.85), location: 0),
            .init(color: color, location: 0.62),
            .init(color: color.mix(with: AppColor.white, by: 0.2), location: 1),
        ])
    }

    /// Behind white words: the category's colour, deep enough at the bottom to read them on.
    static func banner(_ category: PlaceCategory) -> LinearGradient {
        let color = AppColor.pin(category)
        return diagonal([
            .init(color: color.mix(with: AppColor.white, by: 0.12), location: 0),
            .init(color: color, location: 0.4),
            .init(color: color.mix(with: .black, by: 0.28), location: 1),
        ])
    }

    /// CSS `152deg`: top left to bottom right, a little steeper than the diagonal.
    private static func diagonal(_ stops: [Gradient.Stop]) -> LinearGradient {
        LinearGradient(
            stops: stops,
            startPoint: UnitPoint(x: 0.24, y: 0),
            endPoint: UnitPoint(x: 0.76, y: 1)
        )
    }
}

// MARK: - Type

/// Discovery's type scale in San Francisco, the system's font. Sizes are the design's at the default text size and grow with Dynamic Type.
struct TextStyle: Sendable, Hashable {
    let size: CGFloat
    /// `nil` is the font's own, the only one that keeps a single line's letters in the middle of a control.
    let lineHeight: CGFloat?
    let weight: Font.Weight
    /// In em, as the tokens give it.
    var tracking: CGFloat = 0
    var isUppercase = false
    let scalesWith: Font.TextStyle

    static let display1 = TextStyle(size: 40, lineHeight: 40, weight: .black, tracking: -0.032, scalesWith: .largeTitle)
    static let display2 = TextStyle(size: 34, lineHeight: 38, weight: .heavy, tracking: -0.032, scalesWith: .largeTitle)
    static let title1 = TextStyle(size: 30, lineHeight: 35, weight: .semibold, tracking: -0.022, scalesWith: .title)
    static let title2 = TextStyle(size: 24, lineHeight: 29, weight: .bold, tracking: -0.022, scalesWith: .title2)
    static let title3 = TextStyle(size: 22, lineHeight: 26, weight: .heavy, tracking: -0.022, scalesWith: .title3)
    static let headline = TextStyle(size: 20, lineHeight: 25, weight: .bold, tracking: -0.012, scalesWith: .headline)
    static let bodyLarge = TextStyle(size: 19, lineHeight: 26, weight: .regular, scalesWith: .body)
    static let body = TextStyle(size: 17, lineHeight: 23, weight: .regular, scalesWith: .body)
    static let label = TextStyle(size: 17, lineHeight: nil, weight: .semibold, tracking: -0.012, scalesWith: .body)
    static let callout = TextStyle(size: 16, lineHeight: 20, weight: .semibold, tracking: -0.012, scalesWith: .callout)
    static let caption = TextStyle(size: 15, lineHeight: 20, weight: .regular, scalesWith: .subheadline)
    static let micro = TextStyle(size: 13, lineHeight: 15, weight: .bold, tracking: 0.08, isUppercase: true, scalesWith: .footnote)
    static let nano = TextStyle(size: 11, lineHeight: 12, weight: .heavy, tracking: 0.04, scalesWith: .caption2)

    /// A place's name on the map, the size maps write names in.
    static let mapName = TextStyle(size: 13, lineHeight: 15, weight: .semibold, scalesWith: .footnote)
    /// Its category, under it.
    static let mapCategory = TextStyle(size: 12, lineHeight: 14, weight: .semibold, scalesWith: .caption)

    /// Ratings, distances, counts beside text.
    static let numeralCaption = TextStyle(size: 15, lineHeight: 20, weight: .semibold, scalesWith: .subheadline)

    /// The app is in Arabic or Hindi. Their letters join, so tracking would tear them apart, and reach
    /// further up and down than Latin ones, so lines keep the font's own height.
    static let joinsLetters = ["ar", "hi"].contains(Bundle.main.preferredLocalizations.first)

    func weight(_ weight: Font.Weight) -> TextStyle {
        TextStyle(
            size: size, lineHeight: lineHeight, weight: weight,
            tracking: tracking, isUppercase: isUppercase, scalesWith: scalesWith
        )
    }
}

private struct TextStyleModifier: ViewModifier {
    let style: TextStyle
    @ScaledMetric private var size: CGFloat

    init(style: TextStyle) {
        self.style = style
        _size = ScaledMetric(wrappedValue: style.size, relativeTo: style.scalesWith)
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: style.weight))
            .tracking(TextStyle.joinsLetters ? 0 : size * style.tracking)
            .lineHeight(TextStyle.joinsLetters ? nil : style.lineHeight.map { .multiple(factor: $0 / style.size) })
            .textCase(style.isUppercase ? .uppercase : nil)
    }
}

extension View {
    /// Font, tracking, line height and case of a Discovery text style.
    func textStyle(_ style: TextStyle) -> some View {
        modifier(TextStyleModifier(style: style))
    }
}

// MARK: - Direction

extension View {
    /// For a line put together from parts in more than one script, "Beyoğlu · طعام". It runs the way
    /// the screen does; by itself a line follows its first letter, and its parts change places.
    func runsWithTheScreen() -> some View {
        writingDirection(strategy: .layoutBased)
    }
}

extension String {
    /// "@name" for such a line: isolated, so the @ stays in front in a right-to-left one.
    var asHandle: String { "\u{2066}@\(self)\u{2069}" }
}

// MARK: - Offset

private struct ForwardOffset: ViewModifier {
    let forward: CGFloat
    let y: CGFloat
    @Environment(\.layoutDirection) private var layoutDirection

    func body(content: Content) -> some View {
        content.offset(x: layoutDirection == .rightToLeft ? -forward : forward, y: y)
    }
}

extension View {
    /// `offset(x:y:)` that follows the reading direction: SwiftUI mirrors alignments, not offsets.
    func offset(forward: CGFloat, y: CGFloat = 0) -> some View {
        modifier(ForwardOffset(forward: forward, y: y))
    }
}

// MARK: - Spacing

enum Spacing {
    static let hairline: CGFloat = 2
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 6
    static let sm: CGFloat = 8
    static let md: CGFloat = 10
    static let lg: CGFloat = 12
    static let xl: CGFloat = 16
    static let xxl: CGFloat = 20
    static let section: CGFloat = 24
    static let sectionLarge: CGFloat = 32
    static let huge: CGFloat = 40
    static let giant: CGFloat = 48

    /// Screen edge to content.
    static let gutter: CGFloat = 16
    static let rowGap: CGFloat = 12
    /// Smallest touch target.
    static let hitMin: CGFloat = 44
}

// MARK: - Radius

enum Radius {
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let button: CGFloat = 16
    static let field: CGFloat = 18
    static let cta: CGFloat = 20
    static let card: CGFloat = 24
    static let cardLarge: CGFloat = 28
    static let sheet: CGFloat = 32
}

extension Shape where Self == RoundedRectangle {
    static func rounded(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }
}

// MARK: - Elevation

/// Soft neutral shadows; depth never comes from hairlines.
enum Elevation: Sendable {
    case card, cardLarge, float, thumb, pin, cobalt

    fileprivate struct Layer {
        let color: Color
        let y: CGFloat
        let blur: CGFloat
        /// SwiftUI's radius is about half of CSS's blur.
        var radius: CGFloat { blur / 2 }
    }

    private static func shade(_ opacity: Double) -> Color { .black.opacity(opacity) }

    fileprivate var layers: (Layer, Layer) {
        switch self {
        case .card: (Layer(color: Self.shade(0.06), y: 8, blur: 30), Layer(color: Self.shade(0.04), y: 2, blur: 6))
        case .cardLarge: (Layer(color: Self.shade(0.08), y: 16, blur: 44), Layer(color: Self.shade(0.05), y: 3, blur: 10))
        case .float: (Layer(color: Self.shade(0.12), y: 6, blur: 20), Layer(color: Self.shade(0.06), y: 1, blur: 3))
        case .thumb: (Layer(color: Self.shade(0.12), y: 3, blur: 8), Layer(color: Self.shade(0.08), y: 1, blur: 2))
        case .pin: (Layer(color: Self.shade(0.22), y: 4, blur: 12), Layer(color: .clear, y: 0, blur: 0))
        case .cobalt: (Layer(color: AppColor.cobalt500.opacity(0.28), y: 6, blur: 18), Layer(color: .clear, y: 0, blur: 0))
        }
    }
}

extension View {
    /// Discovery's shadow. Put it on an opaque shape (a card's background), not on a tree of text:
    /// a shadow under a shape is drawn once and never re-rendered while scrolling.
    func elevation(_ elevation: Elevation, isOn: Bool = true) -> some View {
        let (far, near) = elevation.layers
        return shadow(color: isOn ? far.color : .clear, radius: far.radius, y: far.y)
            .shadow(color: isOn ? near.color : .clear, radius: near.radius, y: near.y)
    }
}

extension ShapeStyle {
    /// Discovery's gloss: light along the top edge, a soft shade along the bottom.
    func glossy() -> some ShapeStyle {
        shadow(.inner(color: AppColor.white.opacity(0.5), radius: 0.5, y: 1))
            .shadow(.inner(color: .black.opacity(0.12), radius: 3, y: -2))
    }
}

// MARK: - Motion

/// The springs are the plain fade while the person has Reduce Motion on, so no view has to ask.
enum Motion {
    /// Press feedback.
    static var press: Animation { spring(duration: 0.22, bounce: 0.2) }
    /// The default: quick, with a slight overshoot.
    static var pop: Animation { spring(duration: popDuration, bounce: popBounce) }
    /// Larger moves: sheets of content, morphs.
    static var soft: Animation { spring(duration: 0.42, bounce: 0.14) }
    /// The system's sheets come and go on this spring (measured on iOS 27). What moves with them uses it too.
    static let sheet = Spring(duration: 0.35, bounce: 0)
    /// By now a sheet is where it was going.
    static let sheetDuration = 0.5
    /// What spring motion becomes when Reduce Motion is on.
    static let fade = Animation.easeOut(duration: fadeDuration)

    // The same in numbers, for UIKit's animations.
    static let popDuration = 0.36
    static let popBounce = 0.28
    static let fadeDuration = 0.22

    static let pressScale: CGFloat = 0.965
    static let pressScaleTight: CGFloat = 0.94
    static let enterScale: CGFloat = 0.92

    static func spring(duration: TimeInterval, bounce: Double) -> Animation {
        UIAccessibility.isReduceMotionEnabled ? fade : .spring(duration: duration, bounce: bounce)
    }
}
