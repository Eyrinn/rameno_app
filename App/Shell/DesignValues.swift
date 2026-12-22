// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// Values the design uses that no design system token holds. Each color names the Figma
/// variable it is made from.
///
/// A member whose value a token now holds reads that token, and keeps no value of its
/// own. New code reads the token itself.
enum DesignValues {
    /// The inner border of a watched folder row: the theme's `statusWatchedRing`.
    static func watchedRowBorder(_ scheme: ColorScheme) -> Color {
        ThemeTokens.forScheme(scheme).statusWatchedRing
    }

    /// The height of the fade at the bottom of the folder list.
    static let listFadeHeight: CGFloat = 60

    /// The color of the drop shadow of the search field on Home: the color of the
    /// design's composer shadow, `DesignShadow.composer(_:)`.
    static func composerShadow(_ scheme: ColorScheme) -> Color {
        DesignShadow.composer(scheme).color
    }

    /// The space before the icon of the search field on Home: 18 in light, and 16 in
    /// dark.
    static func composerLeading(_ scheme: ColorScheme) -> CGFloat {
        scheme == .dark ? 16 : 18
    }

    /// The space after the last control of the search field on Home: 6 in light, and 4 in
    /// dark.
    static func composerTrailing(_ scheme: ColorScheme) -> CGFloat {
        scheme == .dark ? 4 : 6
    }

    /// The space between the items of the search field on Home: `Primitives.Space._10`.
    static let composerSpacing: CGFloat = Primitives.Space._10

    /// The gradient of the loading dots in the search field: from `color/candle/700` to
    /// `color/candle/700` at 30% in light, and from `color/candle/300` to
    /// `color/candle/100` at 20% in dark.
    static func loadingGradient(_ scheme: ColorScheme) -> LinearGradient {
        let stops = scheme == .dark
            ? [Primitives.Color.candle300, Primitives.Color.candle100.opacity(0.2)]
            : [Primitives.Color.candle700, Primitives.Color.candle700.opacity(0.3)]
        return LinearGradient(colors: stops, startPoint: .leading, endPoint: .trailing)
    }

    /// The ring of the "+" of a search result row: the light theme's `borderStrong`. The
    /// dark design has none.
    static func addButtonRing(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? .clear : ThemeTokens.light.borderStrong
    }

    /// The letter spacing of the section label above the search results: the tracking of
    /// `DesignTextStyle.textSectionLabel`.
    static let sectionLabelTracking: CGFloat = DesignTextStyle.textSectionLabel.tracking

    /// The space beside the text of the search state card: 80 in light, and 32 in dark.
    static func stateCardHorizontalPadding(_ scheme: ColorScheme) -> CGFloat {
        scheme == .dark ? 32 : 80
    }
}
