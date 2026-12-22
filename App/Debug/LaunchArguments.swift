// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

// Debug builds only: a Release build reads no launch argument and holds none of this.
#if DEBUG
import Foundation

/// The launch arguments a Debug build reads, so that a screenshot run can open every
/// screen in every state the design draws:
///
/// - `-startPage folder|home|random`: the screen the app starts on. Home by default.
/// - `-showsSettings YES`: opens the settings sheet.
/// - `-opensTitleSheet folder|search`: opens the title sheet of the first folder row, or
///   of the first synthetic search result, a title that is not in the folder.
/// - `-searchFixture results|searching|offline|unavailable|empty`: the title search
///   answers from synthetic data. It finds results, runs without an end, fails while the
///   device reports itself offline, fails while online, or finds nothing.
/// - `-seedFolder YES`: the folder holds synthetic titles, one of them watched.
/// - `-query "<text>"`: Home starts with this query in the search field and the keyboard
///   down.
/// - `-removesFirstRow YES`: removes the first folder row, so the undo toast shows. Use it
///   with `-seedFolder YES -startPage folder`: alone, it opens an empty in-memory folder,
///   so there is no row to remove and no toast.
///
/// Any argument that needs synthetic data runs the app on an in-memory database. The
/// folder on the device is never read or changed then.
struct LaunchArguments: Equatable {
    /// What the title search answers.
    enum SearchFixture: String, CaseIterable {
        /// Synthetic results for any query, one of them already in the folder.
        case results
        /// A search that runs until a newer query replaces it.
        case searching
        /// The search fails, and the device reports itself offline.
        case offline
        /// The search fails, and the device reports itself online.
        case unavailable
        /// The search finds nothing.
        case empty
    }

    /// Where the title sheet that opens at launch takes its title from.
    enum TitleSheetSource: String, CaseIterable {
        /// The first folder row.
        case folder
        /// The first synthetic search result.
        case search
    }

    var startPage: Page = .home
    var showsSettings = false
    var opensTitleSheet: TitleSheetSource?
    var searchFixture: SearchFixture?
    var seedsFolder = false
    var query: String?
    var removesFirstRow = false

    /// The arguments this process was launched with.
    static let current = LaunchArguments(ProcessInfo.processInfo.arguments)

    /// Reads the arguments from `arguments`, as `ProcessInfo.arguments` lists them. An
    /// argument with no value after it, or with a value it does not know, keeps its
    /// default.
    init(_ arguments: [String]) {
        func value(after flag: String) -> String? {
            guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
            return arguments[index + 1]
        }
        switch value(after: "-startPage") {
        case "folder": startPage = .folder
        case "random": startPage = .random
        default: startPage = .home
        }
        showsSettings = value(after: "-showsSettings") == "YES"
        opensTitleSheet = value(after: "-opensTitleSheet").flatMap(TitleSheetSource.init(rawValue:))
        searchFixture = value(after: "-searchFixture").flatMap(SearchFixture.init(rawValue:))
        seedsFolder = value(after: "-seedFolder") == "YES"
        query = value(after: "-query")
        removesFirstRow = value(after: "-removesFirstRow") == "YES"
    }

    /// Whether the app runs on synthetic data: on an in-memory database, with the
    /// synthetic titles' details.
    var usesSyntheticData: Bool {
        searchFixture != nil || seedsFolder || removesFirstRow || opensTitleSheet == .search
    }
}
#endif
