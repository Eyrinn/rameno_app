// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI
import Testing
import UIKit
@testable import Rameno

/// The rows of the settings sheet set their text in the design's settings row style: at a
/// large text size each row is one line of that style and the padding above and below it.
@MainActor
@Suite struct SettingsSheetRowTests {
    /// Pixels per point of the render, so that a fraction of a point shows.
    private static let scale: CGFloat = 3

    @Test func dataCardHoldsTwoRowsOfTheSettingsRowStyle() async throws {
        let size = DynamicTypeSize.xxxLarge
        let theme = ThemeTokens.forScheme(.dark)
        let pixels = try await Self.renderSettingsSheet(size: size)
        let card = try #require(Self.rgba(theme.bgSheet))

        // A column between the icon and the title of the rows: 24 points to the card, 16 of
        // padding, the 16-point icon and 6 of the 12 points after it. From the top down it
        // crosses the App card, then the Data card with the export and the import rows.
        let column = Int(((24 + 16 + 16 + 6) * Self.scale).rounded())
        let cards = pixels.runs(inColumn: column, matching: card, within: 3, minimumLength: Int(40 * Self.scale))
        try #require(cards.count >= 2, "the sheet shows \(cards.count) cards, not the App and the Data cards")
        let dataCard = cards[1]
        let measured = CGFloat(dataCard.count) / Self.scale
        let expected = 2 * max(53, Self.lineHeight(size: size) + 2 * Primitives.Space._16)

        #expect(abs(measured - expected) <= 1, "the Data card is \(measured) points tall, and two rows of the settings row style are \(expected)")
    }

    /// The height of one line of the settings row style at `size`.
    private static func lineHeight(size: DynamicTypeSize) -> CGFloat {
        let host = UIHostingController(rootView: Text("Export folder")
            .textStyle(.textSettingsRow)
            .fixedSize()
            .environment(\.dynamicTypeSize, size))
        return host.sizeThatFits(in: CGSize(width: 10_000, height: 10_000)).height
    }

    /// The settings sheet on an empty folder in the dark theme, drawn in a window the size
    /// of the screen.
    private static func renderSettingsSheet(size: DynamicTypeSize) async throws -> Pixels {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let host = UIHostingController(rootView: SettingsSheet(
            transfer: .preview(),
            randomSettings: RandomSettings(defaults: .emptyForTests())
        )
            .environment(\.locale, Locale(identifier: "en"))
            .environment(\.dynamicTypeSize, size))
        host.overrideUserInterfaceStyle = .dark
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        try await Task.sleep(for: .seconds(1))

        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        format.preferredRange = .standard
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            _ = window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        return try #require(Pixels(image: image))
    }

    private static func rgba(_ color: Color) -> RGBA? {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        guard UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return nil }
        return RGBA(red: red * 255, green: green * 255, blue: blue * 255, alpha: alpha)
    }
}
