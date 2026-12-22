// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The design's compact card of the last pick on Home: the small poster, the label and
/// the title, and the "Not watched" button. A tap on the card opens the title sheet.
///
/// VoiceOver reads the poster, the label and the title as one button that opens the
/// title, and the "Not watched" button after it.
struct LastPickCardView: View {
    let pick: LastPick
    let open: () -> Void
    let notWatched: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The width of the poster itself, inside its mat.
    private static let posterWidth: CGFloat = 36

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        let shape = RoundedRectangle(cornerRadius: Primitives.Radius._20, style: .continuous)
        // At the largest text sizes the button sits under the title, so the title keeps
        // the whole width of the card.
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Primitives.Space._12))
            : AnyLayout(HStackLayout(spacing: Primitives.Space._12))
        layout {
            Button(action: open) {
                HStack(spacing: Primitives.Space._12) {
                    Poster(url: pick.posterURL, width: Self.posterWidth, style: .smallPassepartout)
                    VStack(alignment: .leading, spacing: Primitives.Space._2) {
                        Text("Last random", comment: "Label above the title on the card of the last pick on Home.")
                            .textStyle(.textCaption)
                            .foregroundStyle(theme.textOnBrandSecondary)
                        title
                            .textStyle(.displayCardTitle)
                            .foregroundStyle(theme.textOnBrand)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint(Text("Opens the title", comment: "VoiceOver hint of a folder row, a search result row or the card of the last pick on Home. It opens the title sheet."))
            AccentButton(
                title: Text("Not watched", comment: "Button on the card of the last pick on Home. It clears the watched mark of the title and hides the card."),
                size: .compact,
                action: notWatched
            )
            .fixedSize(horizontal: !stacked, vertical: false)
            .accessibilityHint(Text(
                "Marks the title as not watched and hides the card",
                comment: "VoiceOver hint of the Not watched button on the card of the last pick on Home."
            ))
        }
        .padding(Primitives.Space._12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.bgBrand, in: shape)
        // A tap on the card's edge opens the title too; the button keeps its own taps.
        .contentShape(shape)
        .onTapGesture(perform: open)
    }

    @ViewBuilder
    private var title: some View {
        if let title = pick.title {
            Text(verbatim: title)
        } else {
            Text("Unknown title", comment: "Title of a folder row while the app has stored nothing about the title.")
        }
    }
}
