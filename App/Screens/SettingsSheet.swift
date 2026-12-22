// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import DesignSystem
import LocalStore
import SwiftUI
import UIKit

/// The settings sheet that the gear on Home opens: the App section with the theme, the
/// language and the automatic watched mark, the Data section with the export and the import
/// of the personal folder, and the "How to use" and "About" rows. The design draws it as one
/// page of sections with no nested pages, so the theme and the kind of import are chosen
/// from a menu on their rows.
struct SettingsSheet: View {
    let transfer: FolderTransferModel
    @AppStorage(Appearance.storageKey) private var appearance: Appearance = .system
    /// The automatic watched mark flag, in the store the random screen reads it from.
    @AppStorage private var marksWatchedAutomatically: Bool
    @State private var choosesFileToImport = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var scheme

    /// - Parameters:
    ///   - transfer: the export and the import of the personal folder.
    ///   - randomSettings: what the random screen stores. The automatic mark toggle writes
    ///     its flag there.
    init(transfer: FolderTransferModel, randomSettings: RandomSettings) {
        self.transfer = transfer
        _marksWatchedAutomatically = AppStorage(
            wrappedValue: RandomSettings.automaticMarkDefault,
            RandomSettings.automaticMarkKey,
            store: randomSettings.defaults
        )
    }

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        // The design draws the rows as cards on a darker ground: the canvas in the light
        // theme and the elevated background in the dark theme.
        let ground = scheme == .dark ? theme.bgElevated : theme.bgCanvas
        ScrollView {
            VStack(spacing: Primitives.Space._12) {
                header(theme: theme)
                SettingsSection(title: Text("App", comment: "Header of the settings section about the app itself.")) {
                    Menu {
                        Picker(selection: $appearance) {
                            ForEach(Appearance.allCases) { option in
                                Text(option.title).tag(option)
                            }
                        } label: {
                            EmptyView()
                        }
                    } label: {
                        SettingsRow(
                            icon: Image("ThemeIcon"),
                            title: Text("Theme", comment: "Settings row that chooses the theme."),
                            value: Text(appearance.title)
                        )
                    }
                    .buttonStyle(.plain)
                    // iOS keeps the language of each app on the app's page in the Settings
                    // app, so the row opens that page and the app has no choice of its own.
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    } label: {
                        SettingsRow(
                            icon: Image(systemName: "globe"),
                            title: Text("Language", comment: "Settings row that shows the language of the app and opens the page of the app in the Settings app, where the language is chosen."),
                            value: Text(Self.languageName(appLocalizations: Bundle.main.preferredLocalizations))
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text(
                        "Opens the settings of the app, where you choose its language",
                        comment: "VoiceOver hint of the language row in the settings."
                    ))
                    SettingsToggleRow(
                        icon: Image(systemName: "checkmark.circle"),
                        title: Text("Mark as watched automatically", comment: "Settings toggle: when it is on, closing a card of the random pick marks its title as watched."),
                        isOn: $marksWatchedAutomatically
                    )
                    .accessibilityHint(Text(
                        "When on, closing a random card marks its title as watched",
                        comment: "VoiceOver hint of the automatic watched mark toggle in the settings."
                    ))
                }
                SettingsSection(title: Text("Data", comment: "Header of the settings section about the data of the folder.")) {
                    Button {
                        Task { await transfer.export() }
                    } label: {
                        SettingsRow(
                            icon: Image("ExportIcon"),
                            title: Text("Export folder", comment: "Settings row that saves the titles of the folder to a file and shares it.")
                        )
                    }
                    .buttonStyle(.plain)
                    Menu {
                        Button {
                            choosesFileToImport = true
                        } label: {
                            Text("Rameno file (JSON)", comment: "Menu item of the folder import: a file that the folder export of this app wrote.")
                        }
                    } label: {
                        SettingsRow(
                            icon: Image("ImportIcon"),
                            title: Text("Import folder", comment: "Settings row that adds the titles of a file to the folder.")
                        )
                    }
                    .buttonStyle(.plain)
                }
                // The design draws these rows before their pages exist. Until then they are
                // not buttons, so a tap on them does nothing.
                SettingsSection(title: nil) {
                    SettingsRow(
                        icon: Image(systemName: "questionmark.circle"),
                        title: Text("How to use", comment: "Settings row for a guide to the app. It has no action yet.")
                    )
                    .accessibilityElement(children: .combine)
                    SettingsRow(
                        icon: Image(systemName: "info.circle"),
                        title: Text("About", comment: "Settings row for information about the app. It has no action yet.")
                    )
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.vertical, Primitives.Space._20)
            .padding(.horizontal, Primitives.Space._24)
        }
        .background(ground)
        .presentationBackground(ground)
        .overlay(alignment: .bottom) {
            if let result = transfer.importResult {
                Toast(message: Text(
                    "Imported \(result.importedCount) titles, skipped \(result.skippedCount)",
                    comment: "Toast after a folder import: how many titles of the file are in the folder now, and how many items of the file the app could not read."
                ))
                .padding(.horizontal, Primitives.Space._24)
                // The sheet keeps the home indicator's area, so the toast sits above it.
                .padding(.bottom, Primitives.Space._16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .task(id: result.id) {
                    try? await Task.sleep(for: .seconds(Primitives.Duration.hold))
                    transfer.dismissResult(result)
                }
            }
        }
        .animation(.easeInOut(duration: Primitives.Duration.base), value: transfer.importResult)
        .sheet(item: Bindable(transfer).exportedFile) { file in
            ShareSheet(items: [file.url]) { transfer.exportClosed(file) }
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
        .fileImporter(isPresented: $choosesFileToImport, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            Task { await transfer.importFile(at: url) }
        }
        .alert(
            Text("Could not export the folder", comment: "Title of the error after the folder export failed."),
            isPresented: Bindable(transfer).exportFailed
        ) {
        } message: {
            Text("Try again.", comment: "Message of the error after the folder export failed.")
        }
        .alert(
            Text("Could not import the file", comment: "Title of the error after a folder import that changed nothing."),
            isPresented: Binding(
                get: { transfer.importFailure != nil },
                set: { if !$0 { transfer.importFailure = nil } }
            ),
            presenting: transfer.importFailure
        ) { _ in
        } message: { failure in
            Text(failure.message)
        }
        .onChange(of: transfer.importResult) { _, result in
            // VoiceOver reads the toast, which appears away from where the person is.
            guard let result else { return }
            AccessibilityNotification.Announcement(result.announcement).post()
        }
    }

    private func header(theme: ThemeTokens) -> some View {
        ZStack {
            Text("Settings", comment: "Title of the settings sheet, and the label of the gear that opens it.")
                .textStyle(.textBodyStrong)
                .foregroundStyle(theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            HStack {
                Spacer()
                Button {
                    dismiss()
                } label: {
                    // The design draws the cross in the primary text color in the light
                    // theme and in the tertiary one in the dark theme, and rings the
                    // button only in the light theme.
                    Image("Close")
                        .renderingMode(.template)
                        .foregroundStyle(scheme == .dark ? theme.textTertiary : theme.textPrimary)
                        .frame(width: IconButton.size, height: IconButton.size)
                        .background(theme.materialChrome, in: Circle())
                        .overlay {
                            if scheme == .light {
                                Circle().strokeBorder(theme.materialChromeStroke, lineWidth: 1)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Close", comment: "Button that closes the settings sheet."))
            }
        }
        .frame(height: 44)
    }
}

/// A group of settings rows on one card, with no line between the rows, and a title above
/// the card where the group has one.
private struct SettingsSection<Rows: View>: View {
    let title: Text?
    @ViewBuilder let rows: Rows
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        VStack(alignment: .leading, spacing: Primitives.Space._8) {
            title?
                .textStyle(.textDetails)
                .textCase(.uppercase)
                .foregroundStyle(theme.textTertiary)
                .padding(.horizontal, Primitives.Space._16)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                rows
            }
            .background(theme.bgSheet, in: RoundedRectangle(cornerRadius: Primitives.Radius._24))
        }
    }
}

/// One settings row: an icon, a title, the current value where the row has one, and a
/// chevron.
private struct SettingsRow: View {
    /// A 16 pt template image.
    let icon: Image
    let title: Text
    var value: Text?
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        HStack(spacing: Primitives.Space._12) {
            SettingsRowIcon(icon: icon)
            title
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            value?
                .foregroundStyle(theme.textSecondary)
            Image("Chevron")
                .renderingMode(.template)
                .foregroundStyle(theme.textTertiary)
                .accessibilityHidden(true)
        }
        .textStyle(.textSettingsRow)
        .padding(Primitives.Space._16)
        .frame(minHeight: 53)
        .contentShape(Rectangle())
    }
}

/// A settings row with a switch in place of the value and the chevron: an icon, a title that
/// may wrap, and the switch.
private struct SettingsToggleRow: View {
    /// A 16 pt template image.
    let icon: Image
    let title: Text
    @Binding var isOn: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let theme = ThemeTokens.forScheme(scheme)
        Toggle(isOn: $isOn) {
            HStack(spacing: Primitives.Space._12) {
                SettingsRowIcon(icon: icon)
                title
                    .foregroundStyle(theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .tint(theme.toggleOn)
        .textStyle(.textSettingsRow)
        .padding(Primitives.Space._16)
        .frame(minHeight: 53)
    }
}

/// The icon at the start of a settings row, in the accent color. VoiceOver skips it, since
/// the title names the row.
private struct SettingsRowIcon: View {
    /// A 16 pt template image: an asset of the app or a system symbol.
    let icon: Image
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        icon
            .renderingMode(.template)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(ThemeTokens.forScheme(scheme).textAccent)
            .frame(width: 16, height: 16)
            .accessibilityHidden(true)
    }
}

extension SettingsSheet {
    /// The name of the app's language in that language, as the language row shows it.
    /// `localizations` is the list the app was launched in, most preferred first, as
    /// `Bundle.preferredLocalizations` gives it.
    static func languageName(appLocalizations localizations: [String]) -> String {
        guard let identifier = localizations.first else { return "" }
        let locale = Locale(identifier: identifier)
        let code = locale.language.languageCode?.identifier ?? identifier
        guard let name = locale.localizedString(forLanguageCode: code), let first = name.first else {
            return identifier
        }
        // Some languages write their own names in lower case; the row starts with a capital.
        return String(first).uppercased(with: locale) + name.dropFirst()
    }
}

/// The system share sheet for the given items. `closed` runs once the sheet has closed.
private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    let closed: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in closed() }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

extension FolderImportFailure {
    /// What the error after the import says.
    var message: LocalizedStringResource {
        switch self {
        case .unreadable:
            LocalizedStringResource(
                "The file could not be opened. The folder has not changed.",
                comment: "Message of the error after a folder import: the file could not be read."
            )
        case .otherFormat:
            LocalizedStringResource(
                "This is not a Rameno folder file. The folder has not changed.",
                comment: "Message of the error after a folder import: the file is not a folder file of this app."
            )
        case .unknownVersion:
            LocalizedStringResource(
                "The app cannot read this version of the file. The folder has not changed.",
                comment: "Message of the error after a folder import: the file has a version of the format the app does not know."
            )
        case .damaged:
            LocalizedStringResource(
                "The file is damaged. The folder has not changed.",
                comment: "Message of the error after a folder import: the folder file has no list of titles."
            )
        case .notStored:
            LocalizedStringResource(
                "The titles could not be saved. The folder has not changed.",
                comment: "Message of the error after a folder import: the app could not store the titles."
            )
        }
    }
}

extension FolderImportResult {
    /// What VoiceOver reads when the toast appears: the same words as the toast.
    var announcement: String {
        String(
            localized: "Imported \(importedCount) titles, skipped \(skippedCount)",
            comment: "Toast after a folder import: how many titles of the file are in the folder now, and how many items of the file the app could not read."
        )
    }
}

extension Appearance {
    /// The name of the theme, as the settings show it.
    var title: LocalizedStringResource {
        switch self {
        case .system: LocalizedStringResource("System", comment: "Theme that follows the device appearance.")
        case .light: LocalizedStringResource("Light", comment: "The light theme.")
        case .dark: LocalizedStringResource("Dark", comment: "The dark theme.")
        }
    }
}

#if DEBUG
extension FolderTransferModel {
    /// A model on an empty in-memory database, for previews.
    static func preview() -> FolderTransferModel {
        FolderTransferModel(store: try! LocalDatabase.inMemory().folderStore, personalFolderName: "My folder")
    }
}

#Preview {
    SettingsSheet(
        transfer: .preview(),
        randomSettings: RandomSettings(defaults: UserDefaults(suiteName: "settings-preview")!)
    )
}
#endif
