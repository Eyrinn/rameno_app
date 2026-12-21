// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// One text style of the design: the font, its size, the height of each line and the
/// letter spacing. `Tokens.swift` holds every style of the design as a static member.
public struct DesignTextStyle: Sendable, Hashable {
    /// The font family as the design names it, such as "SF Pro Text" or "New York".
    public let family: String
    /// The weight on the scale of 100 to 900, where 400 is regular and 600 is semibold.
    public let weight: Int
    /// The font size, in points.
    public let size: CGFloat
    /// The height of one line, in points, or nil for the font's own line height.
    public let lineHeight: CGFloat?
    /// The letter spacing, in points.
    public let tracking: CGFloat

    public init(family: String, weight: Int, size: CGFloat, lineHeight: CGFloat?, tracking: CGFloat) {
        self.family = family
        self.weight = weight
        self.size = size
        self.lineHeight = lineHeight
        self.tracking = tracking
    }

    /// The system font design of the family: serif for New York, and the default design
    /// for every other family, which the design sets in SF Pro.
    public var design: Font.Design {
        family == "New York" ? .serif : .default
    }

    /// The weight as SwiftUI names it. A weight between two steps takes the lower one.
    public var fontWeight: Font.Weight {
        switch weight {
        case ..<200: .ultraLight
        case ..<300: .thin
        case ..<400: .light
        case ..<500: .regular
        case ..<600: .medium
        case ..<700: .semibold
        case ..<800: .bold
        case ..<900: .heavy
        default: .black
        }
    }

    /// The system text style whose default size is the largest one that is not above this
    /// style's size. The style grows with Dynamic Type as that text style does.
    public var relativeTextStyle: Font.TextStyle {
        switch size {
        case 34...: .largeTitle
        case 28...: .title
        case 22...: .title2
        case 20...: .title3
        case 17...: .body
        case 16...: .callout
        case 15...: .subheadline
        case 13...: .footnote
        case 12...: .caption
        default: .caption2
        }
    }

    /// The font of the style at `scale` times its size.
    public func font(scale: CGFloat = 1) -> Font {
        .system(size: size * scale, weight: fontWeight, design: design)
    }

    /// The space the style adds to each line of text at `scale` times its size: the
    /// line height less the font's own line height. Zero when the style keeps the font's
    /// own line height.
    public func extraLineSpace(scale: CGFloat = 1) -> CGFloat {
        guard let lineHeight else { return 0 }
        return max(0, lineHeight * scale - naturalLineHeight(size: size * scale))
    }

    /// The line height of the system font of this style at `size`.
    private func naturalLineHeight(size: CGFloat) -> CGFloat {
        #if canImport(UIKit)
        let base = UIFont.systemFont(ofSize: size, weight: uiWeight)
        let descriptor = design == .serif ? base.fontDescriptor.withDesign(.serif) : nil
        let font = descriptor.map { UIFont(descriptor: $0, size: size) } ?? base
        return font.lineHeight
        #elseif canImport(AppKit)
        let base = NSFont.systemFont(ofSize: size, weight: nsWeight)
        let descriptor = design == .serif ? base.fontDescriptor.withDesign(.serif) : nil
        let font = descriptor.flatMap { NSFont(descriptor: $0, size: size) } ?? base
        return font.ascender - font.descender + font.leading
        #else
        return size * 1.2
        #endif
    }

    #if canImport(UIKit)
    private var uiWeight: UIFont.Weight {
        switch fontWeight {
        case .ultraLight: .ultraLight
        case .thin: .thin
        case .light: .light
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        case .black: .black
        default: .regular
        }
    }
    #elseif canImport(AppKit)
    private var nsWeight: NSFont.Weight {
        switch fontWeight {
        case .ultraLight: .ultraLight
        case .thin: .thin
        case .light: .light
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        case .black: .black
        default: .regular
        }
    }
    #endif
}

/// One drop shadow of the design. `Tokens.swift` holds every effect style of the design
/// as a static member.
public struct DesignShadow: Sendable {
    public let color: Color
    /// The horizontal offset, in points.
    public let x: CGFloat
    /// The vertical offset, in points.
    public let y: CGFloat
    /// The blur as the design gives it, in points.
    public let blur: CGFloat
    /// How far the shadow grows before the blur, in points.
    public let spread: CGFloat

    public init(color: Color, x: CGFloat, y: CGFloat, blur: CGFloat, spread: CGFloat) {
        self.color = color
        self.x = x
        self.y = y
        self.blur = blur
        self.spread = spread
    }

    /// The radius SwiftUI draws the blur with. The design's blur is twice SwiftUI's
    /// radius.
    public var radius: CGFloat { blur / 2 }

    /// The shadow under the search field on Home and under the toast.
    public static func composer(_ scheme: ColorScheme) -> DesignShadow {
        scheme == .dark ? .shadowDarkComposer : .shadowLightComposer
    }

    /// The shadow under the mat of a poster in a passepartout.
    public static func passepartout(_ scheme: ColorScheme) -> DesignShadow {
        scheme == .dark ? .shadowDarkPassepartout : .shadowLightPassepartout
    }
}

extension View {
    /// Sets the text inside in a text style of the design: its font, its letter spacing,
    /// and its line height, which is split above and below each line as the design draws
    /// it. The style grows with Dynamic Type.
    public func textStyle(_ style: DesignTextStyle) -> some View {
        modifier(TextStyleModifier(style: style))
    }

    /// Draws a drop shadow of the design under the view. SwiftUI has no spread, so a
    /// shadow's spread is not drawn; the design's effect styles have none.
    public func shadow(_ shadow: DesignShadow) -> some View {
        self.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
    }
}

private struct TextStyleModifier: ViewModifier {
    let style: DesignTextStyle
    /// How much Dynamic Type grows the style: 1 at the default text size.
    @ScaledMetric private var scale: CGFloat

    init(style: DesignTextStyle) {
        self.style = style
        _scale = ScaledMetric(wrappedValue: 1, relativeTo: style.relativeTextStyle)
    }

    func body(content: Content) -> some View {
        let extra = style.extraLineSpace(scale: scale)
        content
            .font(style.font(scale: scale))
            .tracking(style.tracking * scale)
            .lineSpacing(extra)
            // Line spacing goes only between lines. Half of it above the first line and
            // half below the last one give every line the style's height.
            .padding(.vertical, extra / 2)
    }
}
