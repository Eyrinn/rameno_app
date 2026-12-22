// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import LocalStore
import Testing
@testable import Rameno

/// The card of the last pick on Home, on an in-memory database: the card after a pick,
/// hidden while search shows results, "Not watched", and a new pick in its place.
@MainActor
@Suite struct LastPickModelTests {
    @Test func afterAPickAndACloseHomeShowsTheCardOfThatTitle() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        _ = try await RandomFixtures.addMovies([1, 2, 3], to: store)
        let defaults = UserDefaults.emptyForTests()
        let random = RandomFixtures.model(store: store, defaults: defaults)
        await random.reload()
        random.pick()
        let titleID = try #require(random.card?.titleID)
        await random.close()

        let model = Self.model(store: store, defaults: defaults)
        await model.reload()

        let pick = try #require(model.pick)
        #expect(pick.titleID == titleID)
        #expect(pick.isWatched)
        #expect(pick.title == "Synthetic Film \(titleID.tmdbID)")
        #expect(pick.posterURL == URL(string: "https://image.tmdb.org/t/p/w185/poster-\(titleID.tmdbID).jpg"))
        #expect(model.card(during: .idle) == pick)
    }

    @Test func withNoPickHomeShowsNoCard() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        _ = try await RandomFixtures.addMovies([1], to: store)
        let model = Self.model(store: store, defaults: UserDefaults.emptyForTests())

        await model.reload()

        #expect(model.pick == nil)
        #expect(model.card(during: .idle) == nil)
    }

    @Test func theCardIsHiddenWhileSearchShowsResults() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        let ids = try await RandomFixtures.addMovies([1], to: store)
        let defaults = UserDefaults.emptyForTests()
        RandomSettings(defaults: defaults).lastPick = ids[0]
        let model = Self.model(store: store, defaults: defaults)
        await model.reload()
        let result = TitleSearchResult(
            id: try #require(TitleID(mediaType: .movie, tmdbID: 99)),
            title: "Synthetic Result",
            originalTitle: "Synthetic Result",
            year: 2001,
            posterPath: nil,
            director: nil,
            creator: nil
        )

        #expect(model.card(during: .results([result])) == nil)
        #expect(model.card(during: .idle)?.titleID == ids[0])
        #expect(model.card(during: .searching)?.titleID == ids[0])
        #expect(model.card(during: .noResults)?.titleID == ids[0])
        #expect(model.card(during: .offline)?.titleID == ids[0])
        #expect(model.card(during: .unavailable)?.titleID == ids[0])
    }

    @Test func notWatchedMakesTheTitleUnwatchedAndHidesTheCard() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        _ = try await RandomFixtures.addMovies([1], to: store)
        let defaults = UserDefaults.emptyForTests()
        let random = RandomFixtures.model(store: store, defaults: defaults)
        await random.reload()
        random.pick()
        let titleID = try #require(random.card?.titleID)
        await random.close()
        #expect(try await RandomFixtures.isWatched(titleID, in: store))
        let model = Self.model(store: store, defaults: defaults)
        await model.reload()
        #expect(model.pick != nil)

        await model.markNotWatched()

        #expect(try await RandomFixtures.isWatched(titleID, in: store) == false)
        #expect(model.pick == nil)
        #expect(RandomSettings(defaults: defaults).lastPick == nil)
        let restarted = Self.model(store: store, defaults: defaults)
        await restarted.reload()
        #expect(restarted.pick == nil)
    }

    @Test func aNewPickReplacesTheCard() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        _ = try await RandomFixtures.addMovies([1, 2], to: store)
        let defaults = UserDefaults.emptyForTests()
        let random = RandomFixtures.model(store: store, defaults: defaults)
        let model = Self.model(store: store, defaults: defaults)
        await random.reload()
        random.pick()
        let first = try #require(random.card?.titleID)
        await random.close()
        await model.reload()
        #expect(model.pick?.titleID == first)

        random.pick()
        let second = try #require(random.card?.titleID)
        await random.close()
        await model.reload()

        #expect(first != second)
        #expect(model.pick?.titleID == second)
    }

    @Test func aTitleRemovedFromTheFolderShowsNoCardUntilItComesBack() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        let ids = try await RandomFixtures.addMovies([1], to: store)
        let defaults = UserDefaults.emptyForTests()
        RandomSettings(defaults: defaults).lastPick = ids[0]
        let folder = try await store.ensurePersonalFolder(defaultName: FolderFixtures.folderName)
        let model = Self.model(store: store, defaults: defaults)

        try await store.remove(ids[0], from: folder.id, at: FolderFixtures.date(20_000))
        await model.reload()
        #expect(model.pick == nil)

        try await store.restore(ids[0], in: folder.id)
        await model.reload()
        #expect(model.pick?.titleID == ids[0])
    }

    @Test func theSheetOfTheCardOpensOnTheFolderTitle() async throws {
        let store = try LocalDatabase.inMemory().folderStore
        let ids = try await RandomFixtures.addMovies([1], to: store)
        try await RandomFixtures.setWatched(ids[0], in: store)
        let defaults = UserDefaults.emptyForTests()
        RandomSettings(defaults: defaults).lastPick = ids[0]
        let model = Self.model(store: store, defaults: defaults)
        await model.reload()

        let input = try #require(model.pick?.sheetInput)

        #expect(input.titleID == ids[0])
        #expect(input.isInFolder)
        #expect(input.isWatched)
        #expect(input.result == nil)
        #expect(input.metadata?.title == "Synthetic Film 1")
    }

    private static func model(store: any FolderStore, defaults: UserDefaults) -> LastPickModel {
        LastPickModel(
            store: store,
            settings: RandomSettings(defaults: defaults),
            language: .en,
            personalFolderName: FolderFixtures.folderName,
            now: { FolderFixtures.date(30_000) }
        )
    }
}
