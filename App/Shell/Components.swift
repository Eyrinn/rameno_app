// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The design's page indicator: one dot per screen, and a wider bar for the screen that
/// is shown. VoiceOver reads it as one adjustable element that moves between screens.
struct PageIndicator: View {
    @Binding var page: Page
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        HStack(spacing: Primitives.Space._6) {
            ForEach(Page.allCases) { item in
                Capsule()
                    .fill(item == page ? theme.textPrimary : theme.textTertiary)
                    .frame(width: item == page ? 18 : 6, height: 6)
            }
        }
        .padding(.vertical, Primitives.Space._8)
        .padding(.horizontal, Primitives.Space._12)
        .background(theme.materialChrome, in: Capsule())
        .overlay(Capsule().strokeBorder(theme.materialChromeStroke, lineWidth: 1))
        .animation(.easeInOut(duration: Primitives.Duration.fast), value: page)
        .accessibilityElement()
        .accessibilityLabel(Text("Screen", comment: "VoiceOver label of the page indicator."))
        .accessibilityValue(Text(page.title))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: move(by: 1)
            case .decrement: move(by: -1)
            @unknown default: break
            }
        }
    }

    private func move(by offset: Int) {
        guard let next = Page(rawValue: page.rawValue + offset) else { return }
        withAnimation { page = next }
    }
}

/// The design's filled accent button.
struct AccentButton: View {
    /// The two sizes the design uses: the large button of a screen, and the compact one
    /// inside a card.
    enum Size {
        case large
        case compact
    }

    let title: Text
    /// Whether the title ends with the design's arrow, which leads to another screen.
    var trailingArrow = false
    var size: Size = .large
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        Button(action: action) {
            HStack(spacing: size == .large ? Primitives.Space._8 : Primitives.Space._4) {
                title
                if trailingArrow {
                    // The design sets the arrow as a character after the title.
                    Text(verbatim: "\u{2192}")
                        .accessibilityHidden(true)
                }
            }
            .textStyle(size == .large ? .textBodyStrong : .textButtonCompact)
            .foregroundStyle(theme.textOnAccent)
            .padding(.horizontal, Primitives.Space._24)
            .frame(minHeight: size == .large ? 50 : 36)
            .background(theme.accentFill, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// The design's empty-state card. The folder kind is the brand card with an icon, a
/// serif title, a hint and, where the state leads somewhere, a compact accent button; the
/// other kinds are the plain cards of the search states on Home, with a smaller icon and
/// title, and a secondary button on the service kind alone.
struct EmptyStateCard: View {
    /// The design's kinds of the card.
    enum Kind {
        /// The brand card, as on the empty folder.
        case folder
        /// The search failed while the device was offline. No button.
        case offline
        /// The search failed while the device was online, so the search service did not
        /// answer. Its button tries the search again.
        case service
        /// The search found nothing. No button.
        case noResults
    }

    /// A template image, drawn at 36 points on the folder kind and at 28 on the others.
    let icon: Image
    let title: Text
    let hint: Text
    /// The button of the folder kind and of the service kind. The other kinds have none.
    var actionTitle: Text?
    var action: (() -> Void)?
    var kind: Kind = .folder
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        switch kind {
        case .folder: folderCard
        case .offline, .service, .noResults: searchCard
        }
    }

    private var folderCard: some View {
        let theme = ThemeTokens.forScheme(scheme)
        return VStack(spacing: Primitives.Space._4) {
            icon
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 36, height: 36)
                .foregroundStyle(theme.iconOnBrand)
                .padding(.bottom, Primitives.Space._8)
                .accessibilityHidden(true)
            title
                .textStyle(.displayBrandTitle)
                .foregroundStyle(theme.textOnBrand)
                .accessibilityAddTraits(.isHeader)
            hint
                .textStyle(.textBrandHint)
                .foregroundStyle(theme.textOnBrandSecondary)
            if let actionTitle, let action {
                AccentButton(title: actionTitle, trailingArrow: true, size: .compact, action: action)
                    .padding(.top, Primitives.Space._12)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.vertical, Primitives.Space._20)
        .padding(.horizontal, Primitives.Space._16)
        .frame(maxWidth: .infinity, minHeight: 232)
        .background(theme.bgBrand, in: RoundedRectangle(cornerRadius: Primitives.Radius._20, style: .continuous))
    }

    /// The plain card of a search state. The design sets the offline card's title and
    /// hint in other text styles than the service and nothing-found cards.
    private var searchCard: some View {
        let theme = ThemeTokens.forScheme(scheme)
        let offline = kind == .offline
        return VStack(spacing: Primitives.Space._16) {
            icon
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 28, height: 28)
                .foregroundStyle(theme.textSecondary)
                .accessibilityHidden(true)
            VStack(spacing: Primitives.Space._8) {
                title
                    .textStyle(offline ? .textBodyStrong : .iosHeadline)
                    .foregroundStyle(theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                hint
                    .textStyle(offline ? .textDetails : .iosFootnote)
                    .foregroundStyle(theme.textSecondary)
            }
            .frame(maxWidth: DesignValues.stateCardTextWidth)
            if kind == .service, let actionTitle, let action {
                SecondaryButton(title: actionTitle, action: action)
            }
        }
        .multilineTextAlignment(.center)
        .padding(Primitives.Space._16)
        .frame(maxWidth: .infinity)
        .background(theme.bgElevated, in: RoundedRectangle(cornerRadius: Primitives.Radius._20, style: .continuous))
    }
}
