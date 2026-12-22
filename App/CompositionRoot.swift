// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Account
import APIClient
import AuthenticationServices
import Core
import Foundation
import LocalStore
import os
import Search
import UIKit

/// Builds the app's object graph: it picks the implementation of every contract `Core`
/// declares and hands the rest of the app those contracts, never the implementations.
///
/// This is the only file that may check whether the optional private module is
/// available. It wires the open build alone: every contract gets its open implementation,
/// the app edition included, and a build with or without `Private/` gets the same graph.
@MainActor
final class CompositionRoot {
    /// The edition this build runs as.
    let edition: any AppEdition
    let folderStore: any FolderStore
    let titleSearch: any TitleSearch
    /// Gets the details of the titles in a folder, from the same source as the search.
    let titleDetails: any TitleDetailsProvider
    /// The language a title search asks for: the language the app runs in.
    let searchLanguage: SearchLanguage
    /// The state of the folder screen.
    let folder: FolderModel
    /// The state of the search on Home.
    let search: SearchModel
    /// Builds the state of each title sheet the app opens.
    let titleSheets: TitleSheetFactory
    /// The state of the random pick screen.
    let random: RandomModel
    /// The state of the card of the last pick on Home.
    let lastPick: LastPickModel
    /// The export and import of the personal folder in the settings.
    let transfer: FolderTransferModel
    /// The account. It shares the App Attest session of the title search, and is always
    /// signed out when no API is configured.
    let account: any AccountService

    private let logger = Logger(subsystem: "app.rameno.ios", category: "CompositionRoot")

    init() {
        edition = Self.makeEdition()
        searchLanguage = SearchLanguage(appLocalizations: Bundle.main.preferredLocalizations)
        let services = Self.makeAPIServices(
            SearchConfiguration(
                infoDictionary: Bundle.main.infoDictionary,
                readsPersonalKey: Self.readsPersonalKey
            ),
            logger: logger
        )
        account = services.account
        var searchService: any TitleSearch = services.titleSearch
        var detailsService: any TitleDetailsProvider = services.titleDetails
        var network: any NetworkStatus = SystemNetworkStatus()
        let store: any FolderStore
        #if DEBUG
        // A Debug build started with launch arguments that ask for synthetic data runs
        // on an in-memory database, with the synthetic titles' details and a fixed
        // network status. The search is a fixture only when `-searchFixture` names one;
        // otherwise the configured search answers.
        if let fixtures = LaunchFixtures(LaunchArguments.current) {
            searchService = fixtures.titleSearch(configured: searchService)
            detailsService = fixtures.titleDetails(configured: detailsService)
            network = fixtures.networkStatus(system: network)
            do {
                store = try fixtures.folderStore(personalFolderName: Self.personalFolderName, language: searchLanguage)
            } catch {
                fatalError("Could not open the in-memory database of the launch fixtures: \(error)")
            }
        } else {
            store = Self.openFolderStore()
        }
        #else
        store = Self.openFolderStore()
        #endif
        (titleSearch, titleDetails, folderStore) = (searchService, detailsService, store)
        folder = FolderModel(
            store: folderStore,
            details: titleDetails,
            network: network,
            language: searchLanguage,
            personalFolderName: Self.personalFolderName
        )
        search = SearchModel(
            search: titleSearch,
            store: folderStore,
            language: searchLanguage,
            personalFolderName: Self.personalFolderName
        )
        titleSheets = TitleSheetFactory(
            store: folderStore,
            details: titleDetails,
            network: network,
            language: searchLanguage,
            personalFolderName: Self.personalFolderName
        )
        // The random screen stores the last pick, and Home reads it from the same place.
        let randomSettings = RandomSettings()
        random = RandomModel(
            store: folderStore,
            settings: randomSettings,
            language: searchLanguage,
            personalFolderName: Self.personalFolderName
        )
        lastPick = LastPickModel(
            store: folderStore,
            settings: randomSettings,
            language: searchLanguage,
            personalFolderName: Self.personalFolderName
        )
        // After an import, the folder reads its titles again and gets the metadata of the
        // new ones, and Home reads which titles are in the folder. An import can put the
        // title of the last pick back in the folder, so Home reads the last pick again too.
        transfer = FolderTransferModel(
            store: folderStore,
            personalFolderName: Self.personalFolderName,
            imported: { [folder, search, lastPick] in
                await folder.screenAppeared()
                await search.screenAppeared()
                await lastPick.reload()
            }
        )
        #if DEBUG
        // `-query` starts Home with a query in the field, as if a person typed it.
        if let query = LaunchArguments.current.query {
            search.query = query
        }
        #endif
        // SwiftUI builds the graph once per launch, so this line is logged once per launch.
        // It names the edition alone: `open` or `pro`.
        logger.info("App edition: \(self.edition.kind.rawValue, privacy: .public)")
    }

    /// The folder store on the app's database file. Without its database the app has
    /// nowhere to keep a folder, so it stops with the reason rather than run on a store
    /// that would lose everything.
    private static func openFolderStore() -> any FolderStore {
        let url = URL.applicationSupportDirectory.appending(path: "Rameno/Rameno.sqlite")
        do {
            return try LocalDatabase.open(at: url).folderStore
        } catch {
            fatalError("Could not open the local database at \(url.path): \(error)")
        }
    }

    /// Picks the implementation of the app edition contract. The open build reports the
    /// open edition.
    static func makeEdition() -> any AppEdition {
        OpenAppEdition()
    }

    /// The name of the personal folder the app creates on its first launch.
    static var personalFolderName: String {
        String(
            localized: "My folder",
            comment: "Name of the personal folder the app creates on its first launch."
        )
    }

    /// Whether this build reads the personal TMDB key. Only a debug build does: a release
    /// build is given to people, and the key is a personal one.
    #if DEBUG
    private static let readsPersonalKey = true
    #else
    private static let readsPersonalKey = false
    #endif

    /// What the app reaches through the API, or in its place.
    struct APIServices {
        let titleSearch: any TitleSearch
        let titleDetails: any TitleDetailsProvider
        let account: any AccountService
    }

    /// Picks the title search and the title details by one choice: the proxy when a proxy
    /// URL is configured and the device supports App Attest, otherwise TMDB directly when a
    /// debug build has a personal key, otherwise a search and details that report that
    /// they are not configured. Through the proxy, both share one session.
    static func makeTitleServices(
        _ configuration: SearchConfiguration,
        logger: Logger
    ) -> (any TitleSearch, any TitleDetailsProvider) {
        let services = makeAPIServices(configuration, logger: logger)
        return (services.titleSearch, services.titleDetails)
    }

    /// Picks the title services as `makeTitleServices` does, and the account with them.
    /// The account needs the API: through the proxy it shares the one App Attest session
    /// of the installation, and otherwise it is always signed out.
    static func makeAPIServices(_ configuration: SearchConfiguration, logger: Logger) -> APIServices {
        let attestation = DeviceAppAttestation()
        switch configuration.choice(appAttestSupported: attestation.isSupported) {
        case .proxy(let baseURL):
            logger.info("Title search, title details and the account go through the proxy.")
            // The one App Attest session of the installation. Every API request shares it.
            let session = APISession(
                baseURL: baseURL,
                attestation: attestation,
                keyStore: KeychainKeyIDStore(service: "app.rameno.ios.app-attest")
            )
            return APIServices(
                titleSearch: ProxyTitleSearch(session: session),
                titleDetails: ProxyTitleDetails(session: session),
                account: AccountClient(
                    session: session,
                    keychainService: "app.rameno.ios.account",
                    presentationAnchor: { presentationAnchor() }
                )
            )
        case .direct(let apiKey):
            logger.info("Title search and details go to TMDB directly. The account is not available.")
            return APIServices(
                titleSearch: DirectTMDBTitleSearch(apiKey: apiKey),
                titleDetails: DirectTMDBTitleDetails(apiKey: apiKey),
                account: SignedOutAccountService()
            )
        case .notConfigured:
            logger.info("Title search, title details and the account are not configured.")
            return APIServices(
                titleSearch: NotConfiguredTitleSearch(),
                titleDetails: NotConfiguredTitleDetailsProvider(),
                account: SignedOutAccountService()
            )
        }
    }

    /// The window the passkey and Apple sheets show over: the key window of the app.
    private static func presentationAnchor() -> ASPresentationAnchor {
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
        return windows.first(where: \.isKeyWindow) ?? windows.first ?? ASPresentationAnchor()
    }

    /// Runs once at every launch. The first launch creates the personal folder; every
    /// later launch finds it and creates nothing.
    func prepareLaunch() async {
        do {
            _ = try await folderStore.ensurePersonalFolder(defaultName: Self.personalFolderName)
        } catch {
            logger.error("Could not create the personal folder: \(String(describing: error), privacy: .public)")
        }
    }
}
