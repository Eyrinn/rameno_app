// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Rameno

/// The retry button on the "search unavailable" card shows its whole label at the largest
/// text size, in every language the app ships: a label too wide for one line goes on to
/// the next line instead of ending in an ellipsis.
@MainActor @Suite struct SecondaryButtonLayoutTests {
    /// The width a button has inside a state card on the phone the design draws: 402
    /// points, less 24 on each side of the screen and 16 on each side of the card.
    private static let width: CGFloat = 402 - 48 - 32
    /// The space the button leaves its label: 24 points on each side.
    private static let labelWidth: CGFloat = width - 48

    /// The retry button's label in the Ukrainian localization of the app.
    private func ukrainianRetryLabel() throws -> String {
        let path = try #require(Bundle.main.path(forResource: "uk", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        return bundle.localizedString(forKey: "Try again", value: nil, table: nil)
    }

    private func size(of view: some View, in width: CGFloat) -> CGSize {
        UIHostingController(rootView: view.environment(\.dynamicTypeSize, .accessibility5))
            .sizeThatFits(in: CGSize(width: width, height: CGFloat.greatestFiniteMagnitude))
    }

    @Test func theUkrainianRetryLabelAtTheLargestTextSizeIsNotCut() throws {
        let label = try ukrainianRetryLabel()
        #expect(label != "Try again")

        // The label does not fit on one line in the button.
        let oneLine = size(of: Text(verbatim: label).textStyle(.textButton).fixedSize(), in: .greatestFiniteMagnitude)
        #expect(oneLine.width > Self.labelWidth, "one line of the label is \(oneLine.width) wide")

        // The button is at least as tall as the label set on as many lines as it needs.
        let wrapped = size(of: Text(verbatim: label).textStyle(.textButton), in: Self.labelWidth)
        let button = size(of: SecondaryButton(title: Text(verbatim: label), action: {}), in: Self.width)
        #expect(button.height >= wrapped.height - 0.5, "the button is \(button.height), the label \(wrapped.height)")
    }
}
