// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The design's badge: a short label with an 8-point icon before it, in a capsule 24
/// points tall.
struct Badge: View {
    /// The design's looks of the badge.
    enum Kind {
        /// The plain badge: the secondary text color on a quiet fill.
        case neutral
        /// The badge of a watched title: the watched color, with the text on it.
        case watched
    }

    let title: Text
    /// The name of an 8-point template icon in the asset catalog.
    let icon: String
    var kind: Kind = .neutral
    @Environment(\.colorScheme) private var scheme

    /// The height of the badge in the design.
    static let height: CGFloat = 24

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        HStack(spacing: Primitives.Space._5) {
            DesignIcon(name: icon, size: 8)
                .accessibilityHidden(true)
            title
                .textStyle(.textBadge)
                .lineLimit(1)
        }
        .foregroundStyle(kind == .watched ? theme.textOnWatched : theme.textSecondary)
        .padding(.horizontal, kind == .watched ? Primitives.Space._9 : Primitives.Space._12)
        .frame(height: Self.height)
        .background(fill(theme), in: Capsule())
        .fixedSize()
    }

    private func fill(_ theme: ThemeTokens) -> Color {
        switch kind {
        case .watched:
            theme.statusWatched
        case .neutral:
            // The design fills the neutral badge with the chip fill in light, and with
            // the elevated background in dark.
            scheme == .dark ? theme.bgElevated : theme.chipFill
        }
    }
}
