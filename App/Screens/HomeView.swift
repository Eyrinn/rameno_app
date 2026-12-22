// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import DesignSystem
import LocalStore
import SwiftUI

/// Home, the screen the app starts on: the search field at the bottom, as the design's
/// composer, and above it the design's prompt, the results of a title search, or the
/// state of the search. A tap on a result row opens the title sheet of its title.
///
/// While search shows no results, the card of the last pick sits right above the field.
struct HomeView: View {
    @Bindable var model: SearchModel
    let lastPick: LastPickModel
    /// Opens the title sheet of a search result.
    let open: (TitleSearchResult) -> Void
    /// Opens the title sheet of the last pick.
    let openLastPick: (LastPick) -> Void
    @FocusState private var fieldFocused: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let pick = lastPick.card(during: model.state) {
                LastPickCardView(
                    pick: pick,
                    open: { openLastPick(pick) },
                    notWatched: { Task { await lastPick.markNotWatched() } }
                )
                .padding(.horizontal, Primitives.Space._24)
                // The design puts the card 12 points under the content above it. A card
                // of the search state ends 8 points above its bottom already.
                .padding(.top, Primitives.Space._4)
                .padding(.bottom, Primitives.Space._8)
                .transition(.opacity)
            }
            SearchField(
                query: $model.query,
                focused: $fieldFocused,
                isSearching: model.state == .searching,
                submit: model.submit
            )
            .padding(.horizontal, Primitives.Space._24)
            .padding(.top, Primitives.Space._8)
            // With the keyboard down, the field sits 40 points above the bottom edge of
            // the screen, clear of the home indicator, as the design puts it; with it up,
            // the field sits just above the keyboard.
            .padding(.bottom, fieldFocused ? Primitives.Space._8 : Primitives.Space._40)
        }
        // The page measures the field from the bottom edge of the screen, not from the
        // home indicator's area. The keyboard still pushes the field up.
        .ignoresSafeArea(.container, edges: .bottom)
        .animation(.easeInOut(duration: Primitives.Duration.fast), value: model.state)
        .animation(.easeInOut(duration: Primitives.Duration.fast), value: lastPick.pick)
        .background(theme.bgCanvas)
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .idle:
            HomePrompt()
        case .searching:
            // The design shows the search running in the field itself.
            Color.clear
        case .results(let results):
            SearchResultsCard(
                results: results,
                addedIDs: model.addedIDs,
                // "+" can put the title of the last pick back in the folder. The card
                // reads the folder again, so it shows once search shows no results.
                add: { result in
                    Task {
                        await model.add(result)
                        await lastPick.reload()
                    }
                },
                open: open
            )
        case .noResults:
            stateCard {
                EmptyStateCard(
                    icon: Image(systemName: "magnifyingglass"),
                    title: Text("Nothing found", comment: "Title of the card on Home when a title search finds nothing."),
                    hint: Text(
                        "Try another title or describe the plot in words.",
                        comment: "Hint on the card on Home when a title search finds nothing."
                    ),
                    kind: .noResults
                )
            }
        case .offline:
            stateCard {
                EmptyStateCard(
                    icon: Image("IconWifiSlash28"),
                    title: Text("No connection", comment: "Title of the card on Home when a title search fails while the device is offline."),
                    hint: Text(
                        "Search is unavailable. The folder and random pick still work.",
                        comment: "Hint on the card on Home when a title search fails while the device is offline."
                    ),
                    kind: .offline
                )
            }
        case .unavailable:
            stateCard {
                EmptyStateCard(
                    icon: Image(systemName: "exclamationmark.magnifyingglass"),
                    title: Text("Search is unavailable", comment: "Title of the card on Home when a title search fails while the device is online."),
                    hint: Text(
                        "The search service does not answer. The folder and random pick still work.",
                        comment: "Hint on the card on Home when a title search fails while the device is online."
                    ),
                    actionTitle: Text("Try again", comment: "Button on the card on Home that runs the failed title search again."),
                    action: model.retry,
                    kind: .service
                )
            }
        case .notConfigured:
            stateCard {
                SearchNotConfiguredMessage()
            }
        }
    }

    /// A card of the search state, at the bottom of the space above the field. The space
    /// scrolls when the card does not fit in it, as at the largest text sizes or with the
    /// keyboard up, so no line of the card is cut.
    private func stateCard(@ViewBuilder _ card: () -> some View) -> some View {
        let card = card()
        return GeometryReader { proxy in
            ScrollView {
                card
                    .padding(.horizontal, Primitives.Space._24)
                    .padding(.bottom, Primitives.Space._8)
                    .frame(minHeight: proxy.size.height, alignment: .bottom)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)
            // The card sits right above the field, as the design shows it.
            .defaultScrollAnchor(.bottom)
        }
    }
}

/// The results of a title search: the design's card above the field, with the section
/// label and one row per result. The card sits right above the field and scrolls when the
/// results do not fit.
private struct SearchResultsCard: View {
    let results: [TitleSearchResult]
    let addedIDs: Set<TitleID>
    let add: (TitleSearchResult) -> Void
    let open: (TitleSearchResult) -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    VStack(alignment: .leading, spacing: Primitives.Space._4) {
                        Text("Title matches", comment: "Label above the results of a title search on Home.")
                            .textStyle(.textSectionLabel)
                            .textCase(.uppercase)
                            .foregroundStyle(theme.textTertiary)
                            .padding(.vertical, Primitives.Space._4)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(results) { result in
                            SearchResultRowView(
                                result: result,
                                isAdded: addedIDs.contains(result.id),
                                add: { add(result) },
                                open: { open(result) }
                            )
                        }
                    }
                    .padding(.top, Primitives.Space._16)
                    .padding(.horizontal, Primitives.Space._16)
                    .padding(.bottom, Primitives.Space._20)
                    .background(
                        theme.bgElevated,
                        in: RoundedRectangle(cornerRadius: Primitives.Radius._24, style: .continuous)
                    )
                }
                .padding(.horizontal, Primitives.Space._24)
                .padding(.bottom, Primitives.Space._8)
                .frame(minHeight: proxy.size.height, alignment: .bottom)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)
            // The card sits right above the field, as the design shows it.
            .defaultScrollAnchor(.bottom)
        }
    }
}

/// The design's prompt on Home while nothing has been searched.
private struct HomePrompt: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        VStack(spacing: Primitives.Space._12) {
            Image("Logo")
                .accessibilityHidden(true)
            Text("What shall we watch?", comment: "The prompt on Home while nothing has been searched.")
                .textStyle(.displayPrompt)
                .foregroundStyle(theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(
                "A title, an actor or a mood, by text or by voice",
                comment: "The hint under the prompt on Home."
            )
            .textStyle(.textHint)
            .foregroundStyle(theme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Primitives.Space._24 + Primitives.Space._24)
    }
}

/// The search field at the bottom of Home, as the design's composer: the search icon, the
/// query and the clear button while a person types, and the query with the shimmering
/// loading dots, and no icon or button, while a search runs.
///
/// While the field is edited, it scrolls so that the cursor and the end of the query stay
/// in view; without focus, a long query ends with an ellipsis. The query never runs under
/// the clear button, which takes its own place in the row.
private struct SearchField: View {
    @Binding var query: String
    var focused: FocusState<Bool>.Binding
    let isSearching: Bool
    let submit: () -> Void
    @Environment(\.colorScheme) private var scheme

    /// The height of the composer in the design.
    private static let height: CGFloat = 52
    /// The width and height of the clear button in the design.
    private static let clearSize: CGFloat = 32
    /// The clear button takes touches in a 44-point square around its 32 points.
    private static let clearInset: CGFloat = (44 - clearSize) / 2

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        let showsClear = !isSearching && !query.isEmpty
        HStack(spacing: Primitives.Space._10) {
            if !isSearching {
                DesignIcon(name: "IconSearch12", size: 12)
                    .foregroundStyle(theme.textSecondary)
                    .accessibilityHidden(true)
            }
            TextField(
                text: $query,
                prompt: Text("Film, series or mood", comment: "Placeholder of the search field on Home.")
                    .foregroundStyle(theme.textTertiary)
            ) {
                Text("Search", comment: "VoiceOver label of the search field on Home.")
            }
            .textStyle(.textBody)
            .foregroundStyle(theme.textPrimary)
            .tint(theme.accentFill)
            .focused(focused)
            .submitLabel(.search)
            .autocorrectionDisabled()
            .onSubmit(submit)
            if isSearching {
                LoadingDots()
            } else if showsClear {
                Button {
                    query = ""
                } label: {
                    DesignIcon(name: "Close", size: 8)
                        .foregroundStyle(theme.textSecondary)
                        .frame(width: Self.clearSize, height: Self.clearSize)
                        .background(theme.chipFill, in: Circle())
                        .padding(Self.clearInset)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // The touch area reaches past the button without moving it.
                .padding(.horizontal, -Self.clearInset)
                .accessibilityLabel(Text("Clear", comment: "Button in the search field on Home that clears the query."))
            }
        }
        .padding(.leading, Primitives.Space._16)
        // The design leaves 8 points after the clear button, and 16 after the query when
        // nothing follows it.
        .padding(.trailing, showsClear ? Primitives.Space._8 : Primitives.Space._16)
        .frame(height: Self.height)
        .background(theme.materialChrome, in: Capsule())
        .overlay(Capsule().strokeBorder(theme.materialChromeStroke, lineWidth: 1))
        .shadow(DesignShadow.composer(scheme))
    }
}

/// The design's three loading dots in the search field while a search runs. A band of
/// light moves along them from left to right, one cycle every 2 seconds. With Reduce
/// Motion on, the dots stay still, as at the start of the cycle.
struct LoadingDots: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When the dots appeared. The cycle starts there.
    @State private var start = Date()

    /// The width and height of the dots in the design.
    nonisolated static let size: CGFloat = 16
    /// The width of the band of light in the design.
    nonisolated static let bandWidth: CGFloat = 64
    /// The length of one cycle, in seconds.
    nonisolated static let cycle: TimeInterval = 2
    /// When, in each cycle, the band jumps back to the left of the dots, in seconds.
    nonisolated static let jump: TimeInterval = 4.0 / 3.0
    /// How fast the band moves, in points per second: 32 points before the jump, and 16
    /// after it.
    nonisolated static let speed: CGFloat = 24

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let offset = reduceMotion ? 0 : Self.bandCenter(after: context.date.timeIntervalSince(start))
            DesignValues.loadingBand(scheme)
                .frame(width: Self.bandWidth, height: Self.size)
                // The band is centered on the dots' frame; this puts its center `offset`
                // points from the frame's left edge.
                .offset(x: offset - Self.size / 2)
                .frame(width: Self.size, height: Self.size)
                .mask(DesignIcon(name: "IconLoading16", size: Self.size))
        }
        .frame(width: Self.size, height: Self.size)
        .accessibilityElement()
        .accessibilityLabel(Text("Searching…", comment: "Shown on Home while a title search runs."))
    }

    /// Where the brightest part of the band is, in points from the left edge of the dots,
    /// `elapsed` seconds after they appeared. It moves from 0 to 32 in the first 4/3 of a
    /// second, past every dot, then jumps to −16, where all three dots are pale, and moves
    /// back to 0 by the end of the cycle.
    nonisolated static func bandCenter(after elapsed: TimeInterval) -> CGFloat {
        let time = max(0, elapsed).truncatingRemainder(dividingBy: cycle)
        if time < jump {
            return speed * time
        }
        return -speed * (cycle - time)
    }
}

/// The message on Home in a build where search is not configured.
private struct SearchNotConfiguredMessage: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        Text(
            "Search is not configured in this build",
            comment: "Shown on Home when a title search runs in a build where search is not configured."
        )
        .textStyle(.textDetails)
        .foregroundStyle(theme.textSecondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(Primitives.Space._16)
        // The plain card of the search states.
        .background(theme.bgElevated, in: RoundedRectangle(cornerRadius: Primitives.Radius._20, style: .continuous))
    }
}

#if DEBUG
extension SearchModel {
    /// A model on an empty in-memory database with a search that is not configured, for
    /// previews.
    static func preview() -> SearchModel {
        SearchModel(
            search: NotConfiguredTitleSearch(),
            store: try! LocalDatabase.inMemory().folderStore,
            language: .en,
            personalFolderName: "My folder"
        )
    }
}

#Preview {
    HomeView(model: .preview(), lastPick: .preview(), open: { _ in }, openLastPick: { _ in })
}
#endif
