// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import UIKit

/// A colour with each channel from 0 to 255, and its opacity from 0 to 1.
struct RGBA {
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

    /// Whether the two colours differ by `tolerance` or less in each channel. The margin
    /// of 25 takes in the pixels of a fill that the smoothed edges of a label or an icon
    /// blend into.
    func isClose(to other: RGBA, within tolerance: CGFloat = 25) -> Bool {
        abs(red - other.red) <= tolerance && abs(green - other.green) <= tolerance && abs(blue - other.blue) <= tolerance
    }
}

/// The pixels of an image in sRGB, eight bits a channel.
struct Pixels {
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
        widestColumns(matching: color)?.count
    }

    /// The columns of the widest button filled with `color`, found as `widestRun` finds it.
    func widestColumns(matching color: RGBA) -> Range<Int>? {
        var widest = 0..<0
        var start = 0
        for x in 0..<width {
            var count = 0
            for y in 0..<height where self[x, y].isClose(to: color) {
                count += 1
            }
            if count < 12 {
                start = x + 1
            } else if x + 1 - start > widest.count {
                widest = start..<(x + 1)
            }
        }
        return widest.isEmpty ? nil : widest
    }

    /// The longest run of pixels one above the other in column `x` that are close to
    /// `color`, within `tolerance` in each channel.
    func longestRun(inColumn x: Int, matching color: RGBA, within tolerance: CGFloat = 25) -> Range<Int>? {
        guard (0..<width).contains(x) else { return nil }
        var longest = 0..<0
        var start = 0
        for y in 0..<height {
            if !self[x, y].isClose(to: color, within: tolerance) {
                start = y + 1
            } else if y + 1 - start > longest.count {
                longest = start..<(y + 1)
            }
        }
        return longest.isEmpty ? nil : longest
    }

    /// Every run of at least `minimumLength` pixels one above the other in column `x` that
    /// are close to `color`, within `tolerance` in each channel, from the top down.
    func runs(inColumn x: Int, matching color: RGBA, within tolerance: CGFloat = 25, minimumLength: Int) -> [Range<Int>] {
        guard (0..<width).contains(x) else { return [] }
        var runs: [Range<Int>] = []
        var start = 0
        for y in 0...height {
            if y == height || !self[x, y].isClose(to: color, within: tolerance) {
                if y - start >= minimumLength {
                    runs.append(start..<y)
                }
                start = y + 1
            }
        }
        return runs
    }

    /// The largest difference in one channel between `color` and a pixel of the fill in
    /// the given area. A pixel of the fill is close to `color`, and so is every pixel up
    /// to 2 away from it, so the smoothed edges of the text, the icon and the rounded
    /// ends are left out.
    func largestDeviation(from color: RGBA, columns: Range<Int>, rows: Range<Int>) -> CGFloat? {
        var largest: CGFloat?
        for y in rows {
            for x in columns where isFill(x: x, y: y, color: color, columns: columns, rows: rows) {
                let pixel = self[x, y]
                let deviation = max(abs(pixel.red - color.red), abs(pixel.green - color.green), abs(pixel.blue - color.blue))
                largest = max(largest ?? 0, deviation)
            }
        }
        return largest
    }

    private func isFill(x: Int, y: Int, color: RGBA, columns: Range<Int>, rows: Range<Int>) -> Bool {
        for dy in -2...2 {
            for dx in -2...2 {
                let nx = x + dx
                let ny = y + dy
                guard columns.contains(nx), rows.contains(ny), self[nx, ny].isClose(to: color) else { return false }
            }
        }
        return true
    }
}
