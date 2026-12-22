// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI
import Testing
import UIKit
@testable import Rameno

/// The plain button keeps the design's height at the default text size, and grows with
/// its label at larger text sizes, so the label is never cut.
@MainActor @Suite struct PlainButtonTests {
    /// The height the button takes in a toast on a 402-point-wide phone.
    private func height(at size: DynamicTypeSize) -> CGFloat {
        let button = PlainButton(title: Text(verbatim: "Undo"), action: {})
            .environment(\.dynamicTypeSize, size)
        return UIHostingController(rootView: button)
            .sizeThatFits(in: CGSize(width: 354, height: CGFloat.greatestFiniteMagnitude))
            .height
    }

    @Test func theDefaultTextSizeKeepsTheDesignHeight() {
        #expect(height(at: .large) == PlainButton.height)
    }

    @Test func theLargestTextSizeGrowsTheButtonWithItsLabel() {
        #expect(height(at: .accessibility5) > PlainButton.height)
    }
}
