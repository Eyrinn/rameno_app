// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import LocalStore
import Testing
@testable import Rameno

/// The undo of an automatic watched mark after "Not watched" on Home cleared that mark.
/// The toast says the title was marked watched, so it is not shown for a title that is
/// unwatched again.
@MainActor
@Suite struct RandomUndoAfterNotWatchedTests {
    @Test func aMarkClearedOnHomeWhileTheScreenWasNotShownShowsNoToastOnReturn() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        _ = try await RandomFixtures.addMovies([1], to: store)
        let defaults = UserDefaults.emptyForTests()
        let clock = RandomClock(FolderFixtures.date(10_000))
        let sleeper = RandomSleeper()
        let random = RandomFixtures.model(
            store: store,
            defaults: defaults,
            now: { clock.now },
            sleep: { try await sleeper.sleep(for: $0) }
        )
        await random.screenAppeared()
        random.pick()
        let titleID = try #require(random.card?.titleID)
        // The person goes to Home with the card open, and the app stays in the background
        // for more than a minute: the title is marked watched, and its undo waits.
        random.screenLeft()
        random.enteredBackground()
        clock.advance(by: 61)
        await random.enteredForeground()
        #expect(random.pendingMark?.titleID == titleID)

        // On Home, the person taps "Not watched" on the card of that title.
        let lastPick = Self.lastPick(store: store, defaults: defaults)
        await lastPick.reload()
        await lastPick.markNotWatched()
        #expect(try await RandomFixtures.isWatched(titleID, in: store) == false)

        // Back on the random screen, no toast offers to undo a mark that is gone.
        await random.screenAppeared()
        await random.undoTimer?.value

        #expect(random.pendingMark == nil)
        #expect(await sleeper.requested.isEmpty)
    }

    @Test func aMarkClearedOnHomeDuringItsUndoEndsTheToastOnReturn() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        _ = try await RandomFixtures.addMovies([1], to: store)
        let defaults = UserDefaults.emptyForTests()
        let random = RandomFixtures.model(
            store: store,
            defaults: defaults,
            sleep: { _ in try await Task.sleep(for: .seconds(3_600)) }
        )
        await random.screenAppeared()
        random.pick()
        let titleID = try #require(random.card?.titleID)
        // A swipe up marks the title watched, and the toast shows for 5 seconds.
        await random.close()
        #expect(random.pendingMark?.titleID == titleID)

        // Within those 5 seconds, the person goes to Home and taps "Not watched".
        random.screenLeft()
        let lastPick = Self.lastPick(store: store, defaults: defaults)
        await lastPick.reload()
        await lastPick.markNotWatched()

        // Back on the random screen, the toast is gone.
        await random.screenAppeared()

        #expect(random.pendingMark == nil)
        #expect(random.undoTimer == nil)
    }

    private static func lastPick(store: any FolderStore, defaults: UserDefaults) -> LastPickModel {
        LastPickModel(
            store: store,
            settings: RandomSettings(defaults: defaults),
            language: .en,
            personalFolderName: FolderFixtures.folderName,
            now: { FolderFixtures.date(30_000) }
        )
    }
}
