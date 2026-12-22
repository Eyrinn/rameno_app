// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import DesignSystem
import LocalStore
import SwiftUI

/// The title sheet as the design draws it: a card that floats over a scrim, inset from
/// the sides and the bottom of the screen, with every corner rounded. It shows the poster
/// on its mat, the title, the line with the year, the first genre and the runtime, the
/// director or creator, the cast and the full overview, with the "Add" and "Watched"
/// buttons at the bottom. It has one height. When its content does not fit, the content
/// scrolls inside the card and the buttons stay at the bottom.
///
/// A swipe down, a tap on the scrim and the VoiceOver escape gesture close it.
struct TitleSheetOverlay: View {
    /// The state of the sheet that is open, or nil when none is.
    let model: TitleSheetModel?
    /// Closes the sheet.
    let close: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        ZStack(alignment: .bottom) {
            if model != nil {
                theme.bgScrim
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture(perform: close)
                    // VoiceOver closes the sheet with the escape gesture, which the card
                    // takes.
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }
            if let model {
                TitleSheet(model: model, close: close)
                    .id(ObjectIdentifier(model))
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: Primitives.Duration.base), value: model.map(ObjectIdentifier.init))
    }
}

/// The card of the title sheet, placed at the bottom of the screen.
private struct TitleSheet: View {
    let model: TitleSheetModel
    let close: () -> Void
    /// How far a swipe down has moved the card.
    @State private var dragOffset: CGFloat = 0
    /// Whether the content is taller than the space the card has for it, so it scrolls.
    @State private var contentScrolls = false
    @Environment(\.colorScheme) private var scheme

    /// The height of the card in the design.
    static let height: CGFloat = 576
    /// The space between the bottom of the card and the bottom edge of the screen.
    static let bottomInset: CGFloat = Primitives.Space._40
    /// How far a swipe down moves the card before it closes when the finger lifts.
    static let closingDistance: CGFloat = 120

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        GeometryReader { proxy in
            // The card keeps the design's height while the screen has room for it, and
            // keeps the screen insets of the design when it has not.
            let height = min(Self.height, proxy.size.height - Self.bottomInset - Primitives.Space._24)
            card(theme)
                .frame(height: max(0, height))
                .padding(.horizontal, Primitives.Space._24)
                .padding(.bottom, Self.bottomInset)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .offset(y: dragOffset)
        }
        // The design measures the card from the bottom edge of the screen. The keyboard
        // does not move it.
        .ignoresSafeArea(.container, edges: .bottom)
        .ignoresSafeArea(.keyboard)
        .task { await model.load() }
    }

    private func card(_ theme: ThemeTokens) -> some View {
        let shape = RoundedRectangle(cornerRadius: Primitives.Radius._24, style: .continuous)
        return VStack(spacing: 0) {
            Grabber()
                .padding(.bottom, Primitives.Space._20)
            ScrollView {
                TitleSheetContent(model: model)
                    // The side margins of the card lie inside the scroll view, so the
                    // scroll view does not cut the shadow of the poster's mat on its left.
                    .padding(.horizontal, Primitives.Space._16)
                    // Space under the last line once the content scrolls, so it does not
                    // end against the buttons.
                    .padding(.bottom, contentScrolls ? Primitives.Space._16 : 0)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            // Content that fits does not scroll, so a swipe down anywhere on the card
            // closes it. Content that scrolls takes the swipe; the top of the card still
            // closes it then.
            .scrollDisabled(!contentScrolls)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentSize.height > geometry.containerSize.height + 0.5
            } action: { _, scrolls in
                contentScrolls = scrolls
            }
            TitleSheetButtons(model: model)
                .padding(.horizontal, Primitives.Space._16)
        }
        .padding(.top, Primitives.Space._12)
        .padding(.bottom, Primitives.Space._20)
        .frame(maxWidth: .infinity)
        // Only the card's shape casts the shadow, so the text and the buttons on the card
        // keep the flat fills of the design.
        .background {
            shape
                .fill(theme.bgSheet)
                .shadow(.shadowSheet)
        }
        .contentShape(shape)
        .gesture(swipeDown)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, close)
    }

    /// The swipe that moves the card down with the finger, and closes it when the finger
    /// lifts far enough down or fast enough.
    private var swipeDown: some Gesture {
        DragGesture(minimumDistance: Primitives.Space._8, coordinateSpace: .global)
            .onChanged { value in
                dragOffset = max(0, value.translation.height)
            }
            .onEnded { value in
                let distance = max(value.translation.height, value.predictedEndTranslation.height / 2)
                if distance > Self.closingDistance {
                    close()
                } else {
                    withAnimation(.easeOut(duration: Primitives.Duration.fast)) { dragOffset = 0 }
                }
            }
    }
}

/// The handle at the top of the title sheet's card.
private struct Grabber: View {
    @Environment(\.colorScheme) private var scheme

    /// The width and the height of the handle in the design.
    static let size = CGSize(width: 36, height: 4)

    var body: some View {
        // The design's radius of 3 on a handle 4 high rounds its ends fully, and so does
        // the full radius of the tokens.
        RoundedRectangle(cornerRadius: Primitives.Radius.full, style: .continuous)
            .fill(ThemeTokens.forScheme(scheme).borderStrong)
            .frame(width: Self.size.width, height: Self.size.height)
            .accessibilityHidden(true)
    }
}

/// What the title sheet shows above its buttons: the header, the cast as one paragraph,
/// and the overview, or a note in its place when the details could not be fetched.
private struct TitleSheetContent: View {
    let model: TitleSheetModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        VStack(alignment: .leading, spacing: 0) {
            TitleSheetHeader(model: model)
            if !model.cast.isEmpty {
                Text(
                    "Cast: \(model.cast.joined(separator: ", "))",
                    comment: "The cast of a title on the title sheet, as one line of names that wraps."
                )
                .textStyle(.textDetails)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Primitives.Space._12)
            }
            Group {
                if let overview = model.overview {
                    Text(verbatim: overview)
                        .textStyle(.textSheetOverview)
                        .foregroundStyle(theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                } else if model.showsNoConnection {
                    NoConnectionNote()
                }
            }
            .padding(.top, Primitives.Space._24)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The top of the title sheet: the poster on its mat beside the title, the line with the
/// year, the first genre and the runtime, and the director or creator.
private struct TitleSheetHeader: View {
    let model: TitleSheetModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var scheme

    /// The width of the poster inside its mat, as the design draws it.
    static let posterWidth: CGFloat = 96

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        // At the largest text sizes the poster sits above the text, so the title keeps
        // the whole width of the sheet.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Primitives.Space._16))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Primitives.Space._20))
        layout {
            Poster(url: TMDBImage.largePosterURL(path: model.posterPath), width: Self.posterWidth, style: .passepartout)
            VStack(alignment: .leading, spacing: Primitives.Space._4) {
                title
                    .textStyle(.displaySheetTitle)
                    .foregroundStyle(theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let line = factsLine {
                    Text(verbatim: line)
                        .textStyle(.textDetails)
                        .foregroundStyle(theme.textSecondary)
                }
                if let people = peopleLine {
                    people
                        .textStyle(.textDetails)
                        .foregroundStyle(theme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var title: Text {
        if let title = model.title {
            Text(verbatim: title)
        } else {
            Text("Unknown title", comment: "Title of a folder row while the app has stored nothing about the title.")
        }
    }

    /// The year, the first genre and the runtime, each one only when it is known.
    private var factsLine: String? {
        let parts = [model.year.map { String($0) }, model.genre, model.runtime.map(Self.text)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static func text(_ runtime: TitleSheetRuntime) -> String {
        switch runtime {
        case .movie(let minutes):
            String(localized: "\(minutes) min", comment: "Runtime of a movie on the title sheet, in minutes.")
        case .episode(let minutes):
            String(
                localized: "\(minutes) min / episode",
                comment: "Runtime of one episode of a series on the title sheet, in minutes."
            )
        }
    }

    /// The director of a movie or the creator of a series, when it is known.
    private var peopleLine: Text? {
        if let director = model.director {
            return Text("Director: \(director)", comment: "Line on the title sheet with the director or directors of a movie.")
        }
        if let creator = model.creator {
            return Text("Creator: \(creator)", comment: "Line on the title sheet with the creator or creators of a series.")
        }
        return nil
    }
}

/// The text in place of the overview when the details of a title could not be fetched.
private struct NoConnectionNote: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        HStack(alignment: .firstTextBaseline, spacing: Primitives.Space._8) {
            DesignIcon(name: "IconWifiSlash28", size: 16)
                .foregroundStyle(theme.textTertiary)
                .accessibilityHidden(true)
            Text(
                "No connection. The overview and the cast show when the app is online.",
                comment: "Shown on the title sheet in place of the overview when the details of the title could not be fetched."
            )
            .textStyle(.textSheetOverview)
            .foregroundStyle(theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The buttons at the bottom of the title sheet, each as wide as its label and 16 apart:
/// "Add", which becomes a disabled "In folder" once the folder holds the title, and
/// "Watched", which toggles the watched flag.
private struct TitleSheetButtons: View {
    let model: TitleSheetModel
    @Environment(\.colorScheme) private var scheme

    /// The height of the buttons in the design.
    static let height: CGFloat = 50
    /// How far a label may shrink when its button, stacked, is still too narrow for it.
    static let minimumLabelScale: CGFloat = 0.8

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        // The buttons stack whenever their whole labels do not fit side by side, at any
        // text size and in any language. A stacked label that is still wider than the card
        // shrinks a little and is not cut.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Primitives.Space._16) {
                addButton(theme)
                watchedButton(theme)
            }
            VStack(spacing: Primitives.Space._8) {
                addButton(theme)
                watchedButton(theme)
            }
        }
        .minimumScaleFactor(Self.minimumLabelScale)
        .frame(maxWidth: .infinity)
        .animation(.easeInOut(duration: Primitives.Duration.fast), value: model.isInFolder)
        .animation(.easeInOut(duration: Primitives.Duration.fast), value: model.isWatched)
    }

    /// The design's primary button: a plus and the label on the accent fill.
    private func addButton(_ theme: ThemeTokens) -> some View {
        Button {
            Task { await model.add() }
        } label: {
            HStack(spacing: Primitives.Space._8) {
                DesignIcon(name: model.isInFolder ? "IconCheck12" : "IconPlus12", size: 12)
                    .accessibilityHidden(true)
                Group {
                    if model.isInFolder {
                        Text("In folder", comment: "Disabled button on the title sheet when the folder holds the title.")
                    } else {
                        Text("Add", comment: "Button on the title sheet that adds the title to the folder.")
                    }
                }
                .textStyle(.textButton)
            }
            .foregroundStyle(model.isInFolder ? theme.disabledText : theme.textOnAccent)
            .lineLimit(1)
            .padding(.horizontal, Primitives.Space._24)
            .frame(minHeight: Self.height)
            .background(model.isInFolder ? theme.disabledFill : theme.accentFill, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(model.isInFolder)
    }

    /// The design's secondary button in the look it draws for "Watched". A watched title
    /// keeps the watched fill the app shows for it elsewhere, since the design draws no
    /// watched state of the button.
    @ViewBuilder
    private func watchedButton(_ theme: ThemeTokens) -> some View {
        let label = Text("Watched", comment: "Mark on a folder row whose title is watched, and its VoiceOver value.")
        Group {
            if model.isWatched {
                Button {
                    Task { await model.toggleWatched() }
                } label: {
                    HStack(spacing: Primitives.Space._8) {
                        DesignIcon(name: "IconCheck12", size: 12)
                            .accessibilityHidden(true)
                        label
                            .textStyle(.textButton)
                    }
                    .foregroundStyle(theme.textOnWatched)
                    .lineLimit(1)
                    .padding(.horizontal, Primitives.Space._24)
                    .frame(minHeight: Self.height)
                    .background(theme.statusWatched, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            } else {
                SecondaryButton(title: label, icon: "IconCheck12", showsPressed: true) {
                    Task { await model.toggleWatched() }
                }
            }
        }
        // VoiceOver reads whether the title is watched as the button's state.
        .accessibilityAddTraits(model.isWatched ? .isSelected : [])
        .accessibilityHint(
            model.isWatched
                ? Text("Marks the title as not watched", comment: "VoiceOver hint of the Watched button on the title sheet while the title is watched.")
                : Text("Marks the title as watched", comment: "VoiceOver hint of the Watched button on the title sheet while the title is not watched.")
        )
    }
}

#if DEBUG
#Preview {
    TitleSheetOverlay(model: .preview(), close: {})
}

extension TitleSheetModel {
    /// A model for a synthetic search result on an empty in-memory database that sends no
    /// request, for previews.
    static func preview() -> TitleSheetModel {
        TitleSheetModel(
            input: .search(TitleSearchResult(
                id: TitleID(mediaType: .movie, tmdbID: 1)!,
                title: "A Synthetic Film",
                originalTitle: "A Synthetic Film",
                year: 2001,
                posterPath: nil,
                director: "Ada Example",
                creator: nil
            )),
            store: try! LocalDatabase.inMemory().folderStore,
            details: NotConfiguredTitleDetailsProvider(),
            network: OfflinePreviewNetworkStatus(),
            language: .en,
            personalFolderName: "My folder"
        )
    }
}

extension TitleSheetFactory {
    /// A factory on an empty in-memory database whose sheets send no request, for
    /// previews.
    static func preview() -> TitleSheetFactory {
        TitleSheetFactory(
            store: try! LocalDatabase.inMemory().folderStore,
            details: NotConfiguredTitleDetailsProvider(),
            network: OfflinePreviewNetworkStatus(),
            language: .en,
            personalFolderName: "My folder"
        )
    }
}

/// A network status for previews: always offline, so a preview sends nothing.
private struct OfflinePreviewNetworkStatus: NetworkStatus {
    func isOnline() async -> Bool { false }
}
#endif
