// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import LocalStore
import Observation
import os

/// The last pick as Home shows it: the title the random card showed when it last closed,
/// with what the folder holds about it.
struct LastPick: Equatable {
    let titleID: TitleID
    /// Nil when the app stored nothing about the title.
    let metadata: TitleMetadata?
    let isWatched: Bool

    /// The title in the language the metadata was stored in.
    var title: String? { metadata?.title }

    /// The poster on TMDB's image service, at the size a row shows it.
    var posterURL: URL? { TMDBImage.posterURL(path: metadata?.posterPath) }

    /// What the title sheet opens with when the card is tapped: a title of the folder.
    var sheetInput: TitleSheetInput {
        TitleSheetInput(titleID: titleID, metadata: metadata, result: nil, isInFolder: true, isWatched: isWatched)
    }
}

/// The state of the card of the last pick on Home: the title the random card showed when
/// it last closed, and "Not watched", which clears its watched flag and hides the card.
///
/// The random screen stores the last pick on the device when its card closes, and a new
/// pick replaces it. Home reads it when it appears.
@MainActor
@Observable
final class LastPickModel {
    /// The last pick, while Home has one to show.
    private(set) var pick: LastPick?

    @ObservationIgnored let store: any FolderStore
    @ObservationIgnored let settings: RandomSettings
    @ObservationIgnored let language: SearchLanguage
    @ObservationIgnored private let personalFolderName: String
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var folderID: UUID?
    @ObservationIgnored private let logger = Logger(subsystem: "app.rameno.ios", category: "LastPickModel")

    /// - Parameters:
    ///   - settings: holds the last pick that the random screen stored.
    ///   - language: the language of the app, which the title is shown in.
    ///   - personalFolderName: the name the personal folder gets if the model has to
    ///     create it.
    ///   - now: the current time, which "Not watched" is stored with.
    init(
        store: any FolderStore,
        settings: RandomSettings,
        language: SearchLanguage,
        personalFolderName: String,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.store = store
        self.settings = settings
        self.language = language
        self.personalFolderName = personalFolderName
        self.now = now
    }

    /// The card Home shows while search is in `state`: the last pick, except while search
    /// shows results.
    func card(during state: SearchState) -> LastPick? {
        if case .results = state { return nil }
        return pick
    }

    /// Reads the stored last pick and what the folder holds about it. A title that is no
    /// longer in the folder shows no card. Its last pick stays stored, so the card comes
    /// back when the title does.
    func reload() async {
        guard let titleID = settings.lastPick else {
            pick = nil
            return
        }
        do {
            let folderID = try await personalFolderID()
            guard let item = try await store.items(in: folderID).first(where: { $0.titleID == titleID }) else {
                pick = nil
                return
            }
            let metadata = try await store.metadata(for: [titleID], preferring: language)[titleID]
            pick = LastPick(titleID: titleID, metadata: metadata, isWatched: item.isWatched)
        } catch {
            logger.error("Could not read the last pick: \(String(describing: error), privacy: .public)")
        }
    }

    /// "Not watched": clears the watched flag of the title, and hides the card until the
    /// next pick. When the flag cannot be changed, the card stays, so the person can try
    /// again.
    func markNotWatched() async {
        guard let pick else { return }
        do {
            let folderID = try await personalFolderID()
            try await store.setWatched(false, for: pick.titleID, in: folderID, at: now())
        } catch {
            logger.error("Could not clear the watched flag of the last pick: \(String(describing: error), privacy: .public)")
            return
        }
        // A pick stored since this card was read is a new last pick, and stays.
        if settings.lastPick == pick.titleID {
            settings.lastPick = nil
        }
        await reload()
    }

    /// The id of the personal folder. The model creates the folder when it does not
    /// exist yet.
    private func personalFolderID() async throws -> UUID {
        if let folderID { return folderID }
        let folder = try await store.ensurePersonalFolder(defaultName: personalFolderName)
        folderID = folder.id
        return folder.id
    }
}

#if DEBUG
extension LastPickModel {
    /// A model on an empty in-memory database with no last pick, for previews.
    static func preview() -> LastPickModel {
        LastPickModel(
            store: try! LocalDatabase.inMemory().folderStore,
            settings: RandomSettings(defaults: UserDefaults(suiteName: "preview.lastPick")!),
            language: .en,
            personalFolderName: "My folder"
        )
    }
}
#endif
