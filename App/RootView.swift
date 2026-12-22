// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import SwiftUI

/// The three screens of the carousel, in the order they appear from left to right.
enum Page: Int, CaseIterable, Identifiable {
    case folder
    case home
    case random

    var id: Int { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .folder: LocalizedStringResource("Folder", comment: "Name of the folder screen, read by VoiceOver.")
        case .home: LocalizedStringResource("Home", comment: "Name of the home screen, read by VoiceOver.")
        case .random: LocalizedStringResource("Random", comment: "Name of the random pick screen, read by VoiceOver.")
        }
    }
}

/// The app's root: a paged carousel of Folder, Home and Random that starts on Home, with
/// the page indicator above it and the settings gear on Home. A folder row, a search
/// result row or the card of the last pick on Home opens the title sheet of its title.
struct RootView: View {
    let folder: FolderModel
    let search: SearchModel
    let lastPick: LastPickModel
    let titleSheets: TitleSheetFactory
    let random: RandomModel
    let transfer: FolderTransferModel
    @State private var page: Page = RootView.launchPage
    @State private var showsSettings = RootView.launchShowsSettings
    /// The state of the title sheet that is open, if one is.
    @State private var titleSheet: TitleSheetModel?
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        TabView(selection: $page) {
            FolderView(
                model: folder,
                goHome: { withAnimation { page = .home } },
                open: { row in openTitleSheet(.folder(row)) }
            )
            .tag(Page.folder)
            HomeView(
                model: search,
                lastPick: lastPick,
                open: { result in
                    openTitleSheet(.search(result, isInFolder: search.addedIDs.contains(result.id)))
                },
                openLastPick: { pick in openTitleSheet(pick.sheetInput) }
            )
            .tag(Page.home)
            RandomView(model: random, goHome: { withAnimation { page = .home } })
                .tag(Page.random)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        // The pages reach the bottom edge of the screen, so the folder's fade and toast
        // can sit where the design puts them. Each page still keeps its content out of
        // the home indicator's area.
        .ignoresSafeArea(.container, edges: .bottom)
        .safeAreaInset(edge: .top, spacing: 0) {
            TopBar(page: $page, showsSettings: $showsSettings)
                .padding(.horizontal, Primitives.Space._24)
        }
        .background(theme.bgCanvas.ignoresSafeArea())
        .sheet(isPresented: $showsSettings) {
            SettingsSheet(transfer: transfer)
        }
        // The rows of the folder and of search, and the card of the last pick, show what
        // the sheet changed once it closes.
        .sheet(item: $titleSheet, onDismiss: refreshRows) { model in
            TitleSheet(model: model)
        }
        .task { await openLaunchState() }
        // The folder screen appears whenever it becomes the shown page. Home reads the
        // folder again too, since the folder screen may have removed a title a result
        // shows as added, and reads the last pick the random screen may have stored; the
        // random screen reads the folder again as well. Leaving the random screen ends its
        // session of picks.
        .onChange(of: page, initial: true) { previous, page in
            if previous == .random, page != .random {
                random.screenLeft()
            }
            switch page {
            case .folder: Task { await folder.screenAppeared() }
            case .home:
                Task {
                    await search.screenAppeared()
                    await lastPick.reload()
                }
            case .random: Task { await random.screenAppeared() }
            }
        }
    }

    /// Opens the title sheet with what the screen knows about the title. The model is
    /// built once for each sheet, so its state lives as long as the sheet is open.
    private func openTitleSheet(_ input: TitleSheetInput) {
        titleSheet = titleSheets.model(for: input)
    }

    /// Brings the screens to the state the launch arguments of a Debug build ask for: it
    /// removes the first folder row, and opens the title sheet of the first folder row or
    /// of the first synthetic search result. Each step happens the way a tap does it. A
    /// Release build does nothing here.
    private func openLaunchState() async {
        #if DEBUG
        let launch = LaunchArguments.current
        if launch.removesFirstRow {
            await folder.reload()
            if let row = folder.rows.first {
                await folder.delete(row.id)
            }
        }
        switch launch.opensTitleSheet {
        case .folder:
            await folder.reload()
            if let row = folder.rows.first {
                openTitleSheet(.folder(row))
            }
        case .search:
            await search.screenAppeared()
            if let result = SyntheticTitles.searchResults.first {
                openTitleSheet(.search(result, isInFolder: search.addedIDs.contains(result.id)))
            }
        case nil:
            break
        }
        #endif
    }

    /// Reads the folder again for the folder rows, the titles the folder holds for the
    /// search rows, and the last pick for its card.
    private func refreshRows() {
        Task {
            await folder.reload()
            await search.screenAppeared()
            await lastPick.reload()
        }
    }
}

extension RootView {
    // Debug builds read the launch arguments `LaunchArguments` lists, so a screenshot run
    // can open any screen in any state. Release builds always start on Home with the
    // settings and the title sheet closed.
    #if DEBUG
    static var launchPage: Page { LaunchArguments.current.startPage }
    static var launchShowsSettings: Bool { LaunchArguments.current.showsSettings }
    #else
    static let launchPage: Page = .home
    static let launchShowsSettings = false
    #endif
}

/// The bar above the carousel: the gear on Home, and the page indicator in the middle.
private struct TopBar: View {
    @Binding var page: Page
    @Binding var showsSettings: Bool

    var body: some View {
        ZStack {
            PageIndicator(page: $page)
            HStack {
                if page == .home {
                    IconButton(
                        icon: "Gear",
                        label: Text("Settings", comment: "Title of the settings sheet, and the label of the gear that opens it."),
                        action: { showsSettings = true }
                    )
                    .transition(.opacity)
                }
                Spacer()
            }
        }
        .frame(height: 44)
        .animation(.easeInOut(duration: Primitives.Duration.fast), value: page)
    }
}

// The preview models exist only in Debug builds.
#if DEBUG
#Preview {
    RootView(
        folder: .preview(), search: .preview(), lastPick: .preview(), titleSheets: .preview(),
        random: .preview(), transfer: .preview()
    )
}
#endif
