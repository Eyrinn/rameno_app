// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The addresses of TMDB's image service.
enum TMDBImage {
    /// The widths the app asks posters in.
    enum Width: String {
        /// The width a row shows a poster at.
        case row = "w185"
        /// The width of the poster on the random card.
        case large = "w500"
    }

    /// The poster at `path` at `width`, or nil when there is no path.
    static func posterURL(path: String?, width: Width = .row) -> URL? {
        path.flatMap { URL(string: "https://image.tmdb.org/t/p/\(width.rawValue)\($0)") }
    }

    /// The poster at `path` at the width the title sheet shows it, or nil when there is no
    /// path.
    static func largePosterURL(path: String?) -> URL? {
        path.flatMap { URL(string: "https://image.tmdb.org/t/p/w342\($0)") }
    }
}

/// A title's poster from TMDB's image service, with a plain card in its place while it
/// loads, when it fails, or when the title has no poster.
struct Poster: View {
    /// The design's looks of the poster.
    enum Style {
        /// The poster alone.
        case plain
        /// The poster on a mat with a shadow under it, as on the title sheet.
        case passepartout
        /// The small poster on a thin mat with a shadow under it, as on the card of the
        /// last pick on Home.
        case smallPassepartout
    }

    let url: URL?
    /// The width of the poster itself. A passepartout adds its mat around it.
    var width: CGFloat = 56
    var style: Style = .plain
    @Environment(\.colorScheme) private var scheme

    /// The width of the mat on each side of a poster in a passepartout.
    static let matWidth: CGFloat = Primitives.Space._4
    /// The width of the mat on each side of a poster in a small passepartout.
    static let smallMatWidth: CGFloat = Primitives.Space._2
    /// The corner radius of the mat of a small passepartout. The design has no radius
    /// token this small, and takes the 4-point space token for it.
    static let smallMatRadius: CGFloat = Primitives.Space._4

    var body: some View {
        switch style {
        case .plain:
            image
        case .passepartout:
            framed(matWidth: Self.matWidth, matRadius: Primitives.Radius._12)
        case .smallPassepartout:
            framed(matWidth: Self.smallMatWidth, matRadius: Self.smallMatRadius)
        }
    }

    /// The poster on a mat of `matWidth` on each side, with the design's shadow under it.
    private func framed(matWidth: CGFloat, matRadius: CGFloat) -> some View {
        let theme = ThemeTokens.forScheme(scheme)
        let mat = RoundedRectangle(cornerRadius: matRadius, style: .continuous)
        return image
            .padding(matWidth)
            .background {
                mat
                    .fill(theme.posterMat)
                    .shadow(DesignShadow.passepartout(scheme))
            }
    }

    /// The corner radius of the poster itself. The poster in a small passepartout follows
    /// the corners of its mat.
    private var imageRadius: CGFloat {
        style == .smallPassepartout ? Self.smallMatRadius - Self.smallMatWidth : Primitives.Radius._8
    }

    @ViewBuilder
    private var image: some View {
        let theme = ThemeTokens.forScheme(scheme)
        let shape = RoundedRectangle(cornerRadius: imageRadius, style: .continuous)
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image
                    .resizable()
                    .scaledToFill()
            } else {
                // The design has no icon on the plain card.
                theme.bgSunken
            }
        }
        .frame(width: width, height: width * 3 / 2)
        // The light design warms the poster with the tint, multiplied; the dark design
        // shows it untinted.
        .overlay {
            if scheme == .light {
                theme.posterTint.blendMode(.multiply)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(theme.posterRing, lineWidth: 1))
        .accessibilityHidden(true)
    }
}
