// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import Testing
@testable import Rameno

/// What the random screen stores on the device.
@Suite struct RandomSettingsTests {
    @Test func theAutomaticMarkIsOnByDefault() {
        let settings = RandomSettings(defaults: UserDefaults.emptyForTests())
        #expect(settings.marksWatchedAutomatically)
    }

    @Test func theAutomaticMarkKeepsTheStoredValue() {
        let defaults = UserDefaults.emptyForTests()
        RandomSettings(defaults: defaults).marksWatchedAutomatically = false
        #expect(RandomSettings(defaults: defaults).marksWatchedAutomatically == false)
        #expect(defaults.bool(forKey: RandomSettings.automaticMarkKey) == false)
    }

    @Test func noStoredFiltersIsNoFilter() {
        let settings = RandomSettings(defaults: UserDefaults.emptyForTests())
        #expect(settings.filters == .none)
    }

    @Test func theFiltersAreReadBackAsStored() {
        let defaults = UserDefaults.emptyForTests()
        var filters = PickFilters(genreIDs: [18], decades: [1990])
        filters.setType(.tv, isOn: true)
        filters.setRuntime(.episodeUpTo30)
        RandomSettings(defaults: defaults).filters = filters
        #expect(RandomSettings(defaults: defaults).filters == filters)
    }

    @Test func unreadableStoredFiltersAreNoFilter() {
        let defaults = UserDefaults.emptyForTests()
        defaults.set(Data("not json".utf8), forKey: RandomSettings.filtersKey)
        #expect(RandomSettings(defaults: defaults).filters == .none)
    }

    @Test func noLastPickIsStoredAtFirst() {
        #expect(RandomSettings(defaults: UserDefaults.emptyForTests()).lastPick == nil)
    }

    @Test func theLastPickIsReadBackAsStored() throws {
        let defaults = UserDefaults.emptyForTests()
        let titleID = try #require(TitleID(mediaType: .tv, tmdbID: 42))
        RandomSettings(defaults: defaults).lastPick = titleID
        #expect(RandomSettings(defaults: defaults).lastPick == titleID)
        #expect(defaults.string(forKey: RandomSettings.lastPickKey) == "tmdb:tv:42")
    }

    @Test func clearingTheLastPickRemovesIt() throws {
        let defaults = UserDefaults.emptyForTests()
        let settings = RandomSettings(defaults: defaults)
        settings.lastPick = try #require(TitleID(mediaType: .movie, tmdbID: 7))
        settings.lastPick = nil
        #expect(RandomSettings(defaults: defaults).lastPick == nil)
        #expect(defaults.object(forKey: RandomSettings.lastPickKey) == nil)
    }

    @Test func anUnreadableStoredLastPickIsNone() {
        let defaults = UserDefaults.emptyForTests()
        defaults.set("not a title", forKey: RandomSettings.lastPickKey)
        #expect(RandomSettings(defaults: defaults).lastPick == nil)
    }
}

extension UserDefaults {
    /// A `UserDefaults` of its own, empty, so that no test reads another's values.
    static func emptyForTests() -> UserDefaults {
        let name = "random-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}
