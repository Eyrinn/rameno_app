// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation
import Testing
@testable import Rameno

/// The loading dots in the search field on Home: where the band of light is at each
/// frame of the design's 2-second cycle.
@Suite struct LoadingDotsTests {
    /// The frames of the design's storyboard: seconds since the cycle started, and the
    /// points from the left edge of the dots to the brightest part of the band.
    static let frames: [(elapsed: TimeInterval, center: Double)] = [
        (0, 0),
        (1.0 / 3.0, 8),
        (2.0 / 3.0, 16),
        (1, 24),
        (5.0 / 3.0, -8),
        (2, 0),
        (7.0 / 3.0, 8),
    ]

    @Test(arguments: frames)
    func theBandIsWhereTheDesignDrawsItAtEachFrame(frame: (elapsed: TimeInterval, center: Double)) {
        let center = Double(LoadingDots.bandCenter(after: frame.elapsed))
        #expect(abs(center - frame.center) < 0.001)
    }

    @Test func theBandJumpsFromRightOfTheDotsToLeftOfThemOnce() {
        let before = Double(LoadingDots.bandCenter(after: LoadingDots.jump - 0.0001))
        let after = Double(LoadingDots.bandCenter(after: LoadingDots.jump))
        #expect(abs(before - 32) < 0.01)
        #expect(abs(after + 16) < 0.01)
    }
}
