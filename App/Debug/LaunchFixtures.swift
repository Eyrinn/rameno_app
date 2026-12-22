// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

// Debug builds only: a Release build holds none of this synthetic data.
#if DEBUG
import Core
import Foundation
import LocalStore

/// What a Debug build replaces when its launch arguments ask for synthetic data: the
/// folder store, the title search, the title details and the network status. Every
/// title here is invented.
struct LaunchFixtures {
    let arguments: LaunchArguments

    /// Nil when the launch arguments ask for no synthetic data, so the app runs as a
    /// Release build does.
    init?(_ arguments: LaunchArguments) {
        guard arguments.usesSyntheticData else { return nil }
        self.arguments = arguments
    }

    /// The titles the folder holds at launch: every synthetic folder title with
    /// `-seedFolder YES`, and otherwise the one search result that is in the folder when
    /// the search answers with results.
    var seededTitles: [TitleDetails] {
        if arguments.seedsFolder { return SyntheticTitles.folder }
        if arguments.searchFixture == .results { return [SyntheticTitles.inFolderResult] }
        return []
    }

    /// A new in-memory database that holds `seededTitles` in the personal folder.
    func folderStore(personalFolderName: String, language: SearchLanguage) throws -> any FolderStore {
        SeededFolderStore(
            base: try LocalDatabase.inMemory().folderStore,
            titles: seededTitles,
            watched: [SyntheticTitles.watchedID],
            personalFolderName: personalFolderName,
            language: language
        )
    }

    /// The fixture search the arguments name, or `configured` when they name none.
    func titleSearch(configured: any TitleSearch) -> any TitleSearch {
        arguments.searchFixture.map(FixtureTitleSearch.init(fixture:)) ?? configured
    }

    /// The details of the synthetic titles, and `configured` for every other title.
    func titleDetails(configured: any TitleDetailsProvider) -> any TitleDetailsProvider {
        FixtureTitleDetails(fallback: configured)
    }

    /// An offline status for `-searchFixture offline`, and an online one for every other
    /// synthetic state. The host's own network, `system`, is not read, so a synthetic
    /// state looks the same on every machine.
    func networkStatus(system: any NetworkStatus) -> any NetworkStatus {
        FixedNetworkStatus(isOnline: arguments.searchFixture != .offline)
    }
}

/// The invented titles of the launch fixtures. Their ids are far above the ids TMDB
/// gives, and none has a poster, so nothing about them reaches the network.
enum SyntheticTitles {
    /// The titles of a seeded folder, the first added first. The folder shows the newest
    /// first, so the watched title is its second row, and its first row after
    /// `-removesFirstRow YES`. Both places are on screen at the largest text size, where
    /// only the first rows fit, so that size can be checked on the watched row too.
    static let folder: [TitleDetails] = [
        title(9_000_001, "Harbor of Clocks", year: 2015, director: "Alba Fenwick",
              cast: ["Corin Vale", "Isla Marrow", "Tobin Reyes"], genre: "Drama", runtime: 124,
              overview: "A clockmaker in a port town repairs a tower clock that runs one hour ahead of the tides."),
        title(9_000_003, "Paper Kites", year: 2009, director: "Oren Lisle",
              cast: ["Wren Halloway", "Jasper Quill", "Elodie Brask", "Silas Penrow"], genre: "Comedy", runtime: 105,
              overview: "A school teacher enters her class in a kite contest and learns that the rules change every round."),
        title(9_000_004, "North of the River", year: 1998, director: "Greta Lindqvist",
              cast: ["Rowan Aske"], genre: "Western", runtime: 131,
              overview: "A ferryman refuses to carry one more passenger across the river, and the town takes sides."),
        title(9_000_002, "The Glass Orchard", year: 2021, director: "Mira Osterhout",
              cast: ["Felix Arden", "Noor Calloway"], genre: "Thriller", runtime: 98,
              overview: "Two neighbours notice that the empty greenhouse between their gardens grows fruit in winter."),
        title(9_000_005, "Seventh Floor", year: 2024, director: "Dario Penn",
              cast: ["Ines Holt", "Bram Kestrel"], genre: "Mystery", runtime: 112,
              overview: "An elevator in an old office building stops at a floor that the plans of the building do not show."),
    ]

    /// The id of the one watched title of a seeded folder.
    static let watchedID = folder[3].id

    /// The search result that is in the folder: the second row of the results.
    static let inFolderResult = folder[0]

    /// The title of the first search result. It is not in the folder.
    static let notInFolder = title(
        9_000_101, "Clocks Under the Sea", year: 2019, director: "Alba Fenwick",
        cast: ["Corin Vale", "Isla Marrow", "Tobin Reyes", "Hale Dunmore"], genre: "Adventure", runtime: 116,
        overview: "A diver finds a working clock on a wreck and follows its hands to a second wreck along the coast."
    )

    /// The title of the third search result. It is not in the folder.
    static let documentary = title(
        9_000_102, "The Clock Keepers", year: 2012, director: "Juno Varga",
        cast: ["Pell Ashby"], genre: "Documentary", runtime: 88,
        overview: "Five people who wind the public clocks of one city describe the last night before the clocks went electric."
    )

    /// The results of `-searchFixture results`, for any query. The first is not in the
    /// folder, and the title sheet of `-opensTitleSheet search` shows it.
    static let searchResults: [TitleSearchResult] = [notInFolder, inFolderResult, documentary].map(searchResult)

    /// The synthetic title with `id`, if there is one.
    static func details(for id: TitleID) -> TitleDetails? {
        (folder + [notInFolder, documentary]).first { $0.id == id }
    }

    private static func title(
        _ id: Int, _ name: String, year: Int, director: String, cast: [String],
        genre: String, runtime: Int, overview: String
    ) -> TitleDetails {
        TitleDetails(
            id: TitleID(mediaType: .movie, tmdbID: id)!,
            title: name,
            originalTitle: name,
            year: year,
            posterPath: nil,
            director: director,
            creator: nil,
            cast: cast,
            overview: overview,
            overviewLanguage: .en,
            genres: [TitleGenre(id: id, name: genre)],
            runtime: runtime
        )
    }

    private static func searchResult(_ details: TitleDetails) -> TitleSearchResult {
        TitleSearchResult(
            id: details.id,
            title: details.title,
            originalTitle: details.originalTitle,
            year: details.year,
            posterPath: details.posterPath,
            director: details.director,
            creator: details.creator
        )
    }
}

/// A title search that answers as a launch fixture says.
struct FixtureTitleSearch: TitleSearch {
    let fixture: LaunchArguments.SearchFixture

    func search(_ query: String, language: SearchLanguage) async throws(TitleSearchError) -> [TitleSearchResult] {
        guard SearchQuery(query) != nil else { return [] }
        switch fixture {
        case .results:
            return SyntheticTitles.searchResults
        case .searching:
            // The search runs until a newer query cancels it. Its answer is never shown.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
            }
            return []
        case .offline, .unavailable:
            throw .unavailable
        case .empty:
            return []
        }
    }
}

/// Title details that answer for the synthetic titles, and ask `fallback` for the rest.
struct FixtureTitleDetails: TitleDetailsProvider {
    let fallback: any TitleDetailsProvider

    func details(_ request: TitleDetailsRequest) async throws(TitleDetailsError) -> TitleDetailsResponse {
        let synthetic = request.ids.compactMap(SyntheticTitles.details(for:))
        let others = request.ids.filter { SyntheticTitles.details(for: $0) == nil }
        var response = TitleDetailsResponse(results: [], notFound: [])
        if let rest = TitleDetailsRequest(ids: others, language: request.language, castSize: request.castSize) {
            response = try await fallback.details(rest)
        }
        let order = Dictionary(uniqueKeysWithValues: request.ids.enumerated().map { ($1, $0) })
        response.results = (response.results + synthetic).sorted { order[$0.id, default: 0] < order[$1.id, default: 0] }
        return response
    }
}

/// A network status that never changes.
struct FixedNetworkStatus: NetworkStatus {
    let isOnlineValue: Bool

    init(isOnline: Bool) {
        isOnlineValue = isOnline
    }

    func isOnline() async -> Bool {
        isOnlineValue
    }
}

/// A folder store that writes its seed titles before it answers any call, so no screen
/// reads the folder before the seed is in it.
struct SeededFolderStore: FolderStore {
    let base: any FolderStore
    private let seeding: Task<Void, Never>

    init(base: any FolderStore, titles: [TitleDetails], watched: Set<TitleID>, personalFolderName: String, language: SearchLanguage) {
        self.base = base
        seeding = Task {
            await Self.seed(base, titles: titles, watched: watched, personalFolderName: personalFolderName, language: language)
        }
    }

    /// Adds `titles` to the personal folder a minute apart, the first one first, with
    /// their details as metadata fetched now.
    private static func seed(
        _ store: any FolderStore, titles: [TitleDetails], watched: Set<TitleID>,
        personalFolderName: String, language: SearchLanguage
    ) async {
        let now = Date()
        do {
            let folder = try await store.ensurePersonalFolder(defaultName: personalFolderName)
            for (index, title) in titles.enumerated() {
                let added = now.addingTimeInterval(TimeInterval(index - titles.count) * 60)
                try await store.insert(FolderItem(
                    folderID: folder.id,
                    titleID: title.id,
                    isWatched: watched.contains(title.id),
                    watchedUpdatedAt: added,
                    addedAt: added,
                    updatedAt: added
                ))
            }
            try await store.write(titles.map { TitleMetadata($0, language: language, fetchedAt: now) })
        } catch {
            assertionFailure("Could not seed the synthetic folder: \(error)")
        }
    }

    func ensurePersonalFolder(defaultName: String) async throws -> Folder {
        await seeding.value
        return try await base.ensurePersonalFolder(defaultName: defaultName)
    }

    func folders() async throws -> [Folder] {
        await seeding.value
        return try await base.folders()
    }

    func items(in folderID: UUID) async throws -> [FolderItem] {
        await seeding.value
        return try await base.items(in: folderID)
    }

    func insert(_ item: FolderItem) async throws -> Bool {
        await seeding.value
        return try await base.insert(item)
    }

    func add(_ result: TitleSearchResult, language: SearchLanguage, to folderID: UUID, at date: Date) async throws -> Bool {
        await seeding.value
        return try await base.add(result, language: language, to: folderID, at: date)
    }

    func remove(_ titleID: TitleID, from folderID: UUID, at date: Date) async throws -> Bool {
        await seeding.value
        return try await base.remove(titleID, from: folderID, at: date)
    }

    func restore(_ titleID: TitleID, in folderID: UUID) async throws -> Bool {
        await seeding.value
        return try await base.restore(titleID, in: folderID)
    }

    func setWatched(_ isWatched: Bool, for titleID: TitleID, in folderID: UUID, at date: Date) async throws -> Bool {
        await seeding.value
        return try await base.setWatched(isWatched, for: titleID, in: folderID, at: date)
    }

    func merge(_ items: [FolderFileItem], into folderID: UUID, at date: Date) async throws -> Int {
        await seeding.value
        return try await base.merge(items, into: folderID, at: date)
    }

    func metadata(for titleIDs: [TitleID], preferring language: SearchLanguage) async throws -> [TitleID: TitleMetadata] {
        await seeding.value
        return try await base.metadata(for: titleIDs, preferring: language)
    }

    func write(_ metadata: [TitleMetadata]) async throws {
        await seeding.value
        try await base.write(metadata)
    }
}
#endif
