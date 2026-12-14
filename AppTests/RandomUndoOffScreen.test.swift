// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import LocalStore
import Testing
@testable import Rameno

/// The undo of an automatic watched mark set while the random screen is not the shown
/// page. Only the random screen draws the undo toast.
@MainActor
@Suite struct RandomUndoOffScreenTests {
    @Test func aMarkSetWhileTheScreenIsNotShownKeepsItsUndoUntilTheScreenIsShown() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        _ = try await RandomFixtures.addMovies([1], to: store)
        let clock = RandomClock(FolderFixtures.date(10_000))
        let sleeper = RandomSleeper()
        let model = RandomFixtures.model(store: store, now: { clock.now }, sleep: { try await sleeper.sleep(for: $0) })
        await model.screenAppeared()
        model.pick()
        let titleID = try #require(model.card?.titleID)
        // The person goes to Home with the card open, and the app stays in the background
        // for more than a minute.
        model.screenLeft()
        model.enteredBackground()
        clock.advance(by: 61)

        await model.enteredForeground()
        await model.undoTimer?.value

        #expect(try await RandomFixtures.isWatched(titleID, in: store))
        // No toast was on the screen, so the undo is still owed.
        #expect(model.pendingMark?.titleID == titleID)
        #expect(await sleeper.requested.isEmpty)

        // The person comes back to the random screen: the toast shows for 5 seconds.
        await model.screenAppeared()
        await model.undoTimer?.value

        #expect(await sleeper.requested == [.seconds(5)])
        #expect(model.pendingMark == nil)
    }
}
