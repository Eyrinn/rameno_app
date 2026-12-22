// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI
import Testing
import UIKit
@testable import Rameno

/// A card of the search state on Home keeps all of its content within reach at the
/// largest text size: when the card is taller than the space above the field, that space
/// scrolls, so no line of the card is cut.
@MainActor @Suite struct HomeStateCardLayoutTests {
    /// The space Home has on the phone the design draws, 402 by 874 points, while the
    /// keyboard is up after a person typed a query: the keyboard of that phone in portrait
    /// is about 290 points tall.
    private static let screen = CGSize(width: 402, height: 874 - 290)
    /// The width of a state card on that screen: the screen less 24 points on each side.
    private static let cardWidth: CGFloat = 402 - 48

    /// The height the "search unavailable" card needs to show all of its content.
    private func serviceCardHeight(at size: DynamicTypeSize) -> CGFloat {
        let card = EmptyStateCard(
            icon: Image(systemName: "exclamationmark.magnifyingglass"),
            title: Text("Search is unavailable"),
            hint: Text("The search service does not answer. The folder and random pick still work."),
            actionTitle: Text("Try again"),
            action: {},
            kind: .service
        )
        .environment(\.dynamicTypeSize, size)
        return UIHostingController(rootView: card)
            .sizeThatFits(in: CGSize(width: Self.cardWidth, height: CGFloat.greatestFiniteMagnitude))
            .height
    }

    /// Every scroll view in `view` and below it.
    private func scrollViews(in view: UIView) -> [UIScrollView] {
        let own = (view as? UIScrollView).map { [$0] } ?? []
        return own + view.subviews.flatMap { scrollViews(in: $0) }
    }

    @Test func theServiceCardAtTheLargestTextSizeCanBeScrolledToItsEnd() async throws {
        let model = try SearchFixtures.model(
            search: ScriptedTitleSearch { _ in .failure(.unavailable) },
            network: FakeNetworkStatus(online: true)
        )
        model.query = "Synthetic"
        model.submit()
        await model.searchTask?.value
        #expect(model.state == .unavailable)

        let size = DynamicTypeSize.accessibility5
        let home = HomeView(model: model, open: { _ in })
            .environment(\.dynamicTypeSize, size)
        let controller = UIHostingController(rootView: home)
        let window = UIWindow(frame: CGRect(origin: .zero, size: Self.screen))
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            window.windowScene = scene
        }
        window.frame = CGRect(origin: .zero, size: Self.screen)
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()

        let cardHeight = serviceCardHeight(at: size)
        // The card does not fit in the space above the field.
        #expect(cardHeight > Self.screen.height - controller.view.safeAreaInsets.top - 108)
        // Some scroll view holds the whole card, so a person can reach every line of it.
        #expect(scrollViews(in: controller.view).contains { $0.contentSize.height >= cardHeight })
    }
}
