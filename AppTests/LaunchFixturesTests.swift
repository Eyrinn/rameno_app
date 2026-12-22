// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import Testing
@testable import Rameno

/// Each launch argument of a Debug build selects its state, and the fixtures answer from
/// synthetic data only.
@Suite struct LaunchArgumentsTests {
    @Test func noArgumentsKeepTheDefaults() {
        let launch = LaunchArguments([])

        #expect(launch.startPage == .home)
        #expect(!launch.showsSettings)
        #expect(launch.opensTitleSheet == nil)
        #expect(launch.searchFixture == nil)
        #expect(!launch.seedsFolder)
        #expect(launch.query == nil)
        #expect(!launch.removesFirstRow)
        #expect(LaunchFixtures(launch) == nil)
    }

    @Test func eachArgumentIsRead() {
        let launch = LaunchArguments([
            "Rameno", "-startPage", "folder", "-showsSettings", "YES", "-opensTitleSheet", "search",
            "-searchFixture", "unavailable", "-seedFolder", "YES", "-query", "harbor clocks",
            "-removesFirstRow", "YES",
        ])

        #expect(launch.startPage == .folder)
        #expect(launch.showsSettings)
        #expect(launch.opensTitleSheet == .search)
        #expect(launch.searchFixture == .unavailable)
        #expect(launch.seedsFolder)
        #expect(launch.query == "harbor clocks")
        #expect(launch.removesFirstRow)
    }

    @Test(arguments: LaunchArguments.SearchFixture.allCases)
    func eachSearchFixtureIsRead(_ fixture: LaunchArguments.SearchFixture) {
        #expect(LaunchArguments(["-searchFixture", fixture.rawValue]).searchFixture == fixture)
    }

    @Test func anUnknownValueKeepsTheDefault() {
        let launch = LaunchArguments(["-searchFixture", "sometimes", "-startPage", "nowhere", "-opensTitleSheet"])

        #expect(launch.searchFixture == nil)
        #expect(launch.startPage == .home)
        #expect(launch.opensTitleSheet == nil)
    }

    @Test func aFolderTitleSheetAloneNeedsNoSyntheticData() {
        #expect(LaunchFixtures(LaunchArguments(["-opensTitleSheet", "folder"])) == nil)
        #expect(LaunchFixtures(LaunchArguments(["-query", "harbor"])) == nil)
        #expect(LaunchFixtures(LaunchArguments(["-opensTitleSheet", "search"])) != nil)
        #expect(LaunchFixtures(LaunchArguments(["-seedFolder", "YES"])) != nil)
        #expect(LaunchFixtures(LaunchArguments(["-removesFirstRow", "YES"])) != nil)
    }
}

@Suite struct LaunchFixturesTests {
    private func fixtures(_ arguments: String...) throws -> LaunchFixtures {
        try #require(LaunchFixtures(LaunchArguments(arguments)))
    }

    @Test func resultsAnswerAnyQueryWithOneTitleInTheFolder() async throws {
        let fixtures = try fixtures("-searchFixture", "results")
        let search = fixtures.titleSearch(configured: NotConfiguredTitleSearch())
        let store = try fixtures.folderStore(personalFolderName: "My folder", language: .en)

        let results = try await search.search("any words", language: .en)
        let folder = try await store.ensurePersonalFolder(defaultName: "My folder")
        let inFolder = Set(try await store.items(in: folder.id).map(\.titleID))

        #expect(results == SyntheticTitles.searchResults)
        #expect(results.filter { inFolder.contains($0.id) }.count == 1)
        #expect(!inFolder.contains(try #require(results.first).id))
    }

    @Test func searchingRunsUntilANewerQueryCancelsIt() async throws {
        let search = try fixtures("-searchFixture", "searching").titleSearch(configured: NotConfiguredTitleSearch())
        let task = Task { try await search.search("harbor", language: .en) }

        try await Task.sleep(for: .milliseconds(50))
        task.cancel()

        #expect(try await task.value == [])
    }

    @Test func offlineFailsWhileTheDeviceIsOffline() async throws {
        let fixtures = try fixtures("-searchFixture", "offline")
        let search = fixtures.titleSearch(configured: NotConfiguredTitleSearch())

        await #expect(throws: TitleSearchError.unavailable) {
            try await search.search("harbor", language: .en)
        }
        #expect(await fixtures.networkStatus(system: FixedNetworkStatus(isOnline: true)).isOnline() == false)
    }

    @Test func unavailableFailsWhileTheDeviceIsOnline() async throws {
        let fixtures = try fixtures("-searchFixture", "unavailable")
        let search = fixtures.titleSearch(configured: NotConfiguredTitleSearch())

        await #expect(throws: TitleSearchError.unavailable) {
            try await search.search("harbor", language: .en)
        }
        #expect(await fixtures.networkStatus(system: FixedNetworkStatus(isOnline: true)).isOnline())
    }

    /// Every synthetic state reports the device online, whatever the host's network says,
    /// except `offline`. A synthetic state then looks the same on every machine.
    @Test(arguments: [["-searchFixture", "unavailable"], ["-searchFixture", "results", "-opensTitleSheet", "search"],
                      ["-seedFolder", "YES"]])
    func syntheticStatesReportOnlineOnAnOfflineHost(_ arguments: [String]) async throws {
        let fixtures = try #require(LaunchFixtures(LaunchArguments(arguments)))

        #expect(await fixtures.networkStatus(system: FixedNetworkStatus(isOnline: false)).isOnline())
    }

    @Test func emptyFindsNothing() async throws {
        let search = try fixtures("-searchFixture", "empty").titleSearch(configured: NotConfiguredTitleSearch())

        #expect(try await search.search("harbor", language: .en) == [])
    }

    @Test func withoutASearchFixtureTheConfiguredSearchAnswers() async throws {
        let search = try fixtures("-seedFolder", "YES").titleSearch(configured: NotConfiguredTitleSearch())

        await #expect(throws: TitleSearchError.notConfigured) {
            try await search.search("harbor", language: .en)
        }
    }

    @Test func aSeededFolderHoldsTheSyntheticTitlesWithOneWatched() async throws {
        let store = try fixtures("-seedFolder", "YES").folderStore(personalFolderName: "My folder", language: .en)

        let folder = try await store.ensurePersonalFolder(defaultName: "My folder")
        let items = try await store.items(in: folder.id)
        let metadata = try await store.metadata(for: items.map(\.titleID), preferring: .en)

        #expect(Set(items.map(\.titleID)) == Set(SyntheticTitles.folder.map(\.id)))
        #expect(items.filter(\.isWatched).map(\.titleID) == [SyntheticTitles.watchedID])
        #expect(metadata.count == SyntheticTitles.folder.count)
        #expect(metadata.values.allSatisfy { $0.hasDetails })
    }

    @Test func detailsOfSyntheticTitlesNeedNoService() async throws {
        let details = try fixtures("-seedFolder", "YES").titleDetails(configured: NotConfiguredTitleDetailsProvider())
        let id = SyntheticTitles.notInFolder.id
        let request = try #require(TitleDetailsRequest(ids: [id], language: .en, castSize: .full))

        let response = try await details.details(request)

        #expect(response.results.map(\.id) == [id])
    }

    @Test func detailsOfOtherTitlesGoToTheConfiguredService() async throws {
        let details = try fixtures("-seedFolder", "YES").titleDetails(configured: NotConfiguredTitleDetailsProvider())
        let other = try #require(TitleID(rawValue: "tmdb:movie:1"))
        let request = try #require(TitleDetailsRequest(ids: [other, SyntheticTitles.notInFolder.id], language: .en))

        await #expect(throws: TitleDetailsError.notConfigured) {
            try await details.details(request)
        }
    }
}
