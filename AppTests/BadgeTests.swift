// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI
import Testing
import UIKit
@testable import Rameno

/// The badge keeps the design's height at the default text size. At larger text sizes its
/// capsule grows with its label, so the label never runs out of the capsule, and a label
/// wider than the space it is given ends with an ellipsis instead of running past it.
@MainActor @Suite struct BadgeTests {
    /// The width of the text column of a folder row on a 402-point-wide phone.
    private static let columnWidth: CGFloat = 218

    /// The size the watched badge takes when it is offered the text column of a folder row.
    private func size(of title: Text, at typeSize: DynamicTypeSize) -> CGSize {
        let badge = Badge(title: title, icon: "IconCheck8", kind: .watched)
            .environment(\.dynamicTypeSize, typeSize)
        return UIHostingController(rootView: badge)
            .sizeThatFits(in: CGSize(width: Self.columnWidth, height: CGFloat.greatestFiniteMagnitude))
    }

    @Test func theDefaultTextSizeKeepsTheDesignHeight() {
        #expect(size(of: Text(verbatim: "Watched"), at: .large).height == Badge.height)
    }

    @Test func theLargestTextSizeGrowsTheCapsuleWithItsLabel() {
        #expect(size(of: Text(verbatim: "Watched"), at: .accessibility5).height > Badge.height)
    }

    /// A label as long as the longest translation of the watched mark.
    @Test func aLongLabelAtTheLargestTextSizeStaysInsideTheTextColumn() {
        #expect(size(of: Text(verbatim: "Watchedwatch"), at: .accessibility5).width <= Self.columnWidth)
    }
}
