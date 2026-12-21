// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation
import Testing
@testable import Rameno

/// The loading dots in the search field on Home: where the band of light is at each
/// frame of the design's 2-second cycle.
@Suite struct LoadingDotsTests {
    @Test(arguments: [
        (0.0, 0.0),
        (1.0 / 3.0, 8.0),
        (2.0 / 3.0, 16.0),
        (1.0, 24.0),
        (5.0 / 3.0, -8.0),
        (2.0, 0.0),
        (2.0 + 1.0 / 3.0, 8.0),
    ])
    func theBandIsWhereTheDesignDrawsItAtEachFrame(elapsed: TimeInterval, center: Double) {
        #expect(abs(Double(LoadingDots.bandCenter(after: elapsed)) - center) < 0.001)
    }

    @Test func theBandJumpsFromRightOfTheDotsToLeftOfThemOnce() {
        let jump = LoadingDots.jump
        #expect(abs(Double(LoadingDots.bandCenter(after: jump - 0.0001)) - 32) < 0.01)
        #expect(abs(Double(LoadingDots.bandCenter(after: jump)) - -16) < 0.01)
    }
}
