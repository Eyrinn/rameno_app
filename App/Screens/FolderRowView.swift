// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The design's folder row: the poster, the title, the line with the year, the first
/// genre and the director or creator, a two-line overview and the cast, with the watched
/// toggle and the delete control. A watched title keeps its place and shows the watched
/// look. A tap on the row outside its controls opens the title sheet.
struct FolderRowView: View {
    let row: FolderRow
    let toggleWatched: () -> Void
    let delete: () -> Void
    /// Opens the title sheet of the row's title.
    let open: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        HStack(alignment: .top, spacing: Primitives.Space._12) {
            Poster(url: row.posterURL, width: 56)
            VStack(alignment: .leading, spacing: Primitives.Space._3) {
                title
                    .textStyle(.textBodyStrong)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                if !row.detailsLine.isEmpty {
                    Text(verbatim: row.detailsLine)
                        .textStyle(.textDetails)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(1)
                }
                if let overview = row.overview {
                    Text(verbatim: overview)
                        .textStyle(.iosSubheadline)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(2)
                }
                if row.isWatched || row.castLine != nil {
                    HStack(spacing: Primitives.Space._8) {
                        if row.isWatched {
                            Badge(
                                title: Text("Watched", comment: "Mark on a folder row whose title is watched, and its VoiceOver value."),
                                icon: "IconCheck8",
                                kind: .watched
                            )
                            // The badge keeps its whole label when the line has room, and
                            // the cast takes what is left.
                            .layoutPriority(1)
                            .accessibilityHidden(true)
                        }
                        if let cast = row.castLine {
                            // The cast takes the space the badge leaves, and ends with an
                            // ellipsis before the controls.
                            Text(verbatim: cast)
                                .textStyle(.textCaption)
                                .foregroundStyle(theme.textTertiary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // The toggle sits at the top of the row and the delete control at the bottom.
            VStack(spacing: 0) {
                WatchedToggle(isWatched: row.isWatched, action: toggleWatched)
                Spacer(minLength: Primitives.Space._8)
                DeleteButton(action: delete)
            }
            .frame(width: RowControl.drawnSize)
            .frame(maxHeight: .infinity)
        }
        // The controls column takes the height of the tallest column beside it.
        .fixedSize(horizontal: false, vertical: true)
        .padding(Primitives.Space._12)
        .background {
            // A title that is not watched has no card; a watched one is tinted.
            if row.isWatched {
                RoundedRectangle(cornerRadius: Primitives.Radius._16, style: .continuous)
                    .fill(theme.statusWatchedTint)
                    .overlay(
                        RoundedRectangle(cornerRadius: Primitives.Radius._16, style: .continuous)
                            .strokeBorder(theme.statusWatchedRing, lineWidth: 1)
                    )
            }
        }
        // The whole row opens the sheet; the watched toggle and the delete control keep
        // their own taps.
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Opens the title", comment: "VoiceOver hint of a folder row or a search result row. It opens the title sheet."))
        .accessibilityAction(.default, open)
        .accessibilityValue(
            row.isWatched
                ? Text("Watched", comment: "Mark on a folder row whose title is watched, and its VoiceOver value.")
                : Text(verbatim: "")
        )
        .accessibilityAction(named: watchedActionName, toggleWatched)
        .accessibilityAction(named: Text("Delete", comment: "Control on a folder row that removes the title from the folder, and its VoiceOver action."), delete)
    }

    private var title: Text {
        if let title = row.title {
            Text(verbatim: title)
        } else {
            Text("Unknown title", comment: "Title of a folder row while the app has stored nothing about the title.")
        }
    }

    private var watchedActionName: Text {
        row.isWatched
            ? Text("Mark as not watched", comment: "Control on a folder row that turns the watched mark off, and its VoiceOver action.")
            : Text("Mark as watched", comment: "Control on a folder row that turns the watched mark on, and its VoiceOver action.")
    }

    /// The title, then the line under it and the overview, as VoiceOver reads the row.
    private var accessibilityLabel: Text {
        var parts = [title]
        if !row.detailsLine.isEmpty { parts.append(Text(verbatim: row.detailsLine)) }
        if let overview = row.overview { parts.append(Text(verbatim: overview)) }
        if let cast = row.castLine { parts.append(Text(verbatim: cast)) }
        return parts.dropFirst().reduce(parts[0]) { label, part in label + Text(verbatim: ". ") + part }
    }
}

/// The size of a folder row's controls: drawn 32 points across, as the design draws
/// them, and taking touches 44 points across, Apple's smallest touch target.
private enum RowControl {
    static let drawnSize: CGFloat = 32
    static let touchSize: CGFloat = 44
}

extension View {
    /// Draws the view as a row control: `RowControl.drawnSize` across in the layout, with
    /// a touch area of `RowControl.touchSize` across around the same center.
    fileprivate func rowControlFrame() -> some View {
        let overhang = (RowControl.touchSize - RowControl.drawnSize) / 2
        return frame(width: RowControl.drawnSize, height: RowControl.drawnSize)
            .frame(width: RowControl.touchSize, height: RowControl.touchSize)
            .contentShape(Rectangle())
            // The touch area reaches past the drawn control on every side, but the layout
            // keeps only the drawn size.
            .padding(-overhang)
    }
}

/// The round toggle of a folder row that marks its title watched.
private struct WatchedToggle: View {
    let isWatched: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        Button(action: action) {
            DesignIcon(name: "IconCheck12", size: 12)
                .foregroundStyle(isWatched ? theme.textOnWatched : theme.textTertiary)
                .frame(width: RowControl.drawnSize, height: RowControl.drawnSize)
                .background {
                    if isWatched {
                        Circle().fill(theme.statusWatched)
                    } else {
                        Circle().strokeBorder(theme.borderStrong, lineWidth: 1.5)
                    }
                }
                .rowControlFrame()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            isWatched
                ? Text("Mark as not watched", comment: "Control on a folder row that turns the watched mark off, and its VoiceOver action.")
                : Text("Mark as watched", comment: "Control on a folder row that turns the watched mark on, and its VoiceOver action.")
        )
    }
}

/// The control of a folder row that removes its title from the folder.
private struct DeleteButton: View {
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        Button(action: action) {
            DesignIcon(name: "IconTrash16", size: 16)
                .foregroundStyle(theme.textTertiary)
                .rowControlFrame()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Delete", comment: "Control on a folder row that removes the title from the folder, and its VoiceOver action."))
    }
}
