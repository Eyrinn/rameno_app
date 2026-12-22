// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI
import Testing
import UIKit
@testable import Rameno

/// The "Add" and "Watched" buttons of the title sheet show their whole labels at the large
/// text sizes below the accessibility sizes, in the longer Ukrainian text, on the phone the
/// tests run on: each button is at least as wide as its icon, its label and its padding.
@MainActor
@Suite struct TitleSheetButtonFitTests {
    @Test(arguments: [DynamicTypeSize.xxLarge, .xxxLarge])
    func ukrainianButtonsShowTheirWholeLabels(size: DynamicTypeSize) async throws {
        let locale = Locale(identifier: "uk")
        let theme = ThemeTokens.forScheme(.dark)
        let pixels = try await Self.renderTitleSheet(locale: locale, size: size)

        let sheet = try #require(Self.rgba(theme.bgSheet))
        let addFill = try #require(Self.rgba(theme.accentFill)).over(sheet)
        let watchedFill = try #require(Self.rgba(theme.accentTintPressed)).over(sheet)

        let add = try #require(pixels.widestRun(matching: addFill), "no Add button on the sheet")
        let watched = try #require(pixels.widestRun(matching: watchedFill), "no Watched button on the sheet")
        let addNeeds = Self.buttonWidth(Text("Add"), locale: locale, size: size)
        let watchedNeeds = Self.buttonWidth(Text("Watched"), locale: locale, size: size)

        #expect(CGFloat(add) >= addNeeds - 4, "Add is \(add) points wide and needs \(addNeeds)")
        #expect(CGFloat(watched) >= watchedNeeds - 4, "Watched is \(watched) points wide and needs \(watchedNeeds)")
    }

    /// The "Add" button keeps the flat fill of its token around its icon and its label, as
    /// the design draws it. The shadow of the card falls only outside the card, and not on
    /// what the card holds.
    @Test func addButtonFillIsFlatAroundItsLabel() async throws {
        let theme = ThemeTokens.forScheme(.dark)
        let pixels = try await Self.renderTitleSheet(locale: Locale(identifier: "en"), size: .large)

        let sheet = try #require(Self.rgba(theme.bgSheet))
        let addFill = try #require(Self.rgba(theme.accentFill)).over(sheet)

        let columns = try #require(pixels.widestColumns(matching: addFill), "no Add button on the sheet")
        // A column inside the left padding of the button, clear of its rounded end and of
        // its icon, crosses the whole height of the fill.
        let rows = try #require(pixels.longestRun(inColumn: columns.lowerBound + 12, matching: addFill))
        let deviation = try #require(pixels.largestDeviation(from: addFill, columns: columns, rows: rows))

        #expect(deviation <= 1, "the fill of Add is up to \(deviation) steps away from its token")
    }

    /// The width a button of the sheet needs to show `label` whole: the 12-point icon, the
    /// 8 points after it, the label and 24 points on each side.
    private static func buttonWidth(_ label: Text, locale: Locale, size: DynamicTypeSize) -> CGFloat {
        let host = UIHostingController(rootView: label
            .textStyle(.textButton)
            .fixedSize()
            .environment(\.locale, locale)
            .environment(\.dynamicTypeSize, size))
        let fitting = host.sizeThatFits(in: CGSize(width: 10_000, height: 10_000))
        return 12 + 8 + fitting.width.rounded(.up) + 48
    }

    /// The title sheet of a synthetic title in the dark theme, drawn in a window the size
    /// of the screen, at one pixel per point.
    private static func renderTitleSheet(locale: Locale, size: DynamicTypeSize) async throws -> Pixels {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let host = UIHostingController(rootView: TitleSheetOverlay(model: .preview(), close: {})
            .environment(\.locale, locale)
            .environment(\.dynamicTypeSize, size))
        host.overrideUserInterfaceStyle = .dark
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        try await Task.sleep(for: .seconds(1))

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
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
