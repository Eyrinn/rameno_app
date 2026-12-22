// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI
import Testing
import UIKit
@testable import Rameno

/// The shadow of the poster's mat on the title sheet falls on its left side as it falls on
/// its right side, as the design draws it. Nothing around the poster cuts it.
@MainActor
@Suite struct TitleSheetPosterShadowTests {
    @Test func posterShadowShowsOnBothSidesOfTheMat() async throws {
        let theme = ThemeTokens.forScheme(.dark)
        let pixels = try await Self.renderTitleSheet()

        let sheet = try #require(Self.rgba(theme.bgSheet))
        let mat = try #require(Self.rgba(theme.posterMat))

        // The columns of the mat: on the left half of the screen, each one holds a long
        // run of the mat's color, at the left and the right side of the poster.
        let matColumns = (0..<(pixels.width / 2)).filter { x in
            (pixels.longestRun(inColumn: x, matching: mat)?.count ?? 0) >= 100
        }
        let left = try #require(matColumns.first, "no poster mat on the sheet")
        let right = try #require(matColumns.last)
        #expect(right - left > 80, "the mat is \(right - left) points wide")
        let rows = try #require(pixels.longestRun(inColumn: left, matching: mat))
        let row = rows.lowerBound + rows.count / 2

        // Four points outside the mat on each side, at the middle of its height, clear of
        // the smoothed edge of the mat.
        let leftShadow = Self.darkening(of: pixels[left - 4, row], from: sheet)
        let rightShadow = Self.darkening(of: pixels[right + 4, row], from: sheet)

        #expect(rightShadow >= 3, "no shadow on the right of the mat: \(rightShadow)")
        #expect(
            leftShadow >= rightShadow / 2,
            "the shadow on the left of the mat is \(leftShadow) and on the right \(rightShadow)"
        )
    }

    /// How much darker `pixel` is than `background`, in the channel it differs most in.
    private static func darkening(of pixel: RGBA, from background: RGBA) -> CGFloat {
        max(background.red - pixel.red, background.green - pixel.green, background.blue - pixel.blue)
    }

    /// The title sheet of a synthetic title in the dark theme, drawn in a window the size
    /// of the screen, at one pixel per point.
    private static func renderTitleSheet() async throws -> Pixels {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let host = UIHostingController(rootView: TitleSheetOverlay(model: .preview(), close: {})
            .environment(\.locale, Locale(identifier: "en"))
            .environment(\.dynamicTypeSize, .large))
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
