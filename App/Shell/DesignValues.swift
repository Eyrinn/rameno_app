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

    /// The band of light that moves along the loading dots in the search field: the
    /// theme's `textAccent` in the middle, fading to a pale color a quarter of the band
    /// away on each side. The pale color is `color/candle/700` at 30% in light, and
    /// `color/candle/100` at 20% in dark; no token holds it.
    static func loadingBand(_ scheme: ColorScheme) -> LinearGradient {
        let pale = scheme == .dark
            ? Primitives.Color.candle100.opacity(0.2)
            : Primitives.Color.candle700.opacity(0.3)
        let bright = ThemeTokens.forScheme(scheme).textAccent
        return LinearGradient(
            stops: [
                .init(color: pale, location: 0),
                .init(color: pale, location: 0.25),
                .init(color: bright, location: 0.5),
                .init(color: pale, location: 0.75),
                .init(color: pale, location: 1),
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    /// The ring of the "+" of a search result row: the light theme's `borderStrong`. The
    /// dark design has none.
    static func addButtonRing(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? .clear : ThemeTokens.light.borderStrong
    }

    /// The letter spacing of the section label above the search results: the tracking of
    /// `DesignTextStyle.textSectionLabel`.
    static let sectionLabelTracking: CGFloat = DesignTextStyle.textSectionLabel.tracking

    /// The width of the title and hint of a search state card on Home, in both themes.
    static let stateCardTextWidth: CGFloat = 272
}
