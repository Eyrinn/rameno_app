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

/// A colour with each channel from 0 to 255, and its opacity from 0 to 1.
private struct RGBA {
    let red: CGFloat
    let green: CGFloat
    let blue: CGFloat
    let alpha: CGFloat

    /// The colour as it shows over an opaque `background`.
    func over(_ background: RGBA) -> RGBA {
        RGBA(
            red: red * alpha + background.red * (1 - alpha),
            green: green * alpha + background.green * (1 - alpha),
            blue: blue * alpha + background.blue * (1 - alpha),
            alpha: 1
        )
    }

    /// Whether the two colours differ by 25 or less in each channel. The shadow of the
    /// sheet darkens the fill of a button by up to 20 steps around its label.
    func isClose(to other: RGBA) -> Bool {
        abs(red - other.red) <= 25 && abs(green - other.green) <= 25 && abs(blue - other.blue) <= 25
    }
}

/// The pixels of an image in sRGB, eight bits a channel.
private struct Pixels {
    let width: Int
    let height: Int
    private let bytes: [UInt8]

    init?(image: UIImage) {
        guard let cgImage = image.cgImage, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        self.width = width
        self.height = height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ) else { return false }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        self.bytes = bytes
    }

    subscript(x: Int, y: Int) -> RGBA {
        let index = (y * width + x) * 4
        return RGBA(red: CGFloat(bytes[index]), green: CGFloat(bytes[index + 1]), blue: CGFloat(bytes[index + 2]), alpha: 1)
    }

    /// The width of the widest button filled with `color`: the longest run of side-by-side
    /// columns that each hold at least 12 pixels of it. The label covers only the middle
    /// of a button, so every column of the button keeps its fill above and below it.
    func widestRun(matching color: RGBA) -> Int? {
        var widest = 0
        var run = 0
        for x in 0..<width {
            var count = 0
            for y in 0..<height where self[x, y].isClose(to: color) {
                count += 1
            }
            run = count >= 12 ? run + 1 : 0
            widest = max(widest, run)
        }
        return widest > 0 ? widest : nil
    }
}
