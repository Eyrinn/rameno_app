// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation
import Testing

/// Every corner radius on the title sheet comes from the design tokens, so a radius the
/// design changes reaches the sheet when the tokens are generated again.
@Suite struct TitleSheetRadiusTokenTests {
    @Test func everyCornerRadiusIsADesignToken() throws {
        let source = try String(contentsOf: Self.titleSheetSource, encoding: .utf8)
        let lines = source.components(separatedBy: .newlines)
        let radii = lines.enumerated().filter { $0.element.contains("cornerRadius") }
        #expect(!radii.isEmpty, "the title sheet source names no corner radius")
        for (index, line) in radii {
            let names = line.contains("Primitives.Radius.")
            #expect(names, "line \(index + 1) of TitleSheet.swift sets a corner radius that is not a design token: \(line.trimmingCharacters(in: .whitespaces))")
        }
    }

    /// The source file of the title sheet, found from the place of this file.
    private static var titleSheetSource: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("App/Screens/TitleSheet.swift")
    }
}
