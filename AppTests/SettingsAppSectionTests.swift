// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import LocalStore
import SwiftUI
import Testing
import UIKit
@testable import Rameno

/// The App section of the settings sheet: the automatic watched mark toggle writes the flag
/// the random screen reads, and the language row names the app's language.
@MainActor
@Suite struct SettingsAppSectionTests {
    @Test func theToggleIsOnWhileNothingIsStored() async throws {
        let defaults = UserDefaults.emptyForTests()

        let (window, toggle) = try await Self.automaticMarkSwitch(defaults: defaults)
        defer { window.isHidden = true }

        #expect(toggle.isOn)
    }

    @Test func theToggleShowsAStoredOff() async throws {
        let defaults = UserDefaults.emptyForTests()
        RandomSettings(defaults: defaults).marksWatchedAutomatically = false

        let (window, toggle) = try await Self.automaticMarkSwitch(defaults: defaults)
        defer { window.isHidden = true }

        #expect(toggle.isOn == false)
    }

    @Test func turningTheToggleOffLeavesAClosedRandomCardsTitleUnwatched() async throws {
        let defaults = UserDefaults.emptyForTests()
        let (window, toggle) = try await Self.automaticMarkSwitch(defaults: defaults)
        defer { window.isHidden = true }

        toggle.setOn(false, animated: false)
        toggle.sendActions(for: .valueChanged)
        try await Task.sleep(for: .milliseconds(200))

        #expect(RandomSettings(defaults: defaults).marksWatchedAutomatically == false)
        let store = try LocalDatabase.inMemory().folderStore
        _ = try await RandomFixtures.addMovies([1], to: store)
        let model = RandomFixtures.model(store: store, defaults: defaults)
        await model.reload()
        model.pick()
        let titleID = try #require(model.card?.titleID)
        await model.close()
        #expect(try await RandomFixtures.isWatched(titleID, in: store) == false)
    }

    @Test func turningTheToggleBackOnMarksAClosedRandomCardsTitleWatched() async throws {
        let defaults = UserDefaults.emptyForTests()
        RandomSettings(defaults: defaults).marksWatchedAutomatically = false
        let (window, toggle) = try await Self.automaticMarkSwitch(defaults: defaults)
        defer { window.isHidden = true }

        toggle.setOn(true, animated: false)
        toggle.sendActions(for: .valueChanged)
        try await Task.sleep(for: .milliseconds(200))

        #expect(RandomSettings(defaults: defaults).marksWatchedAutomatically)
        let store = try LocalDatabase.inMemory().folderStore
        _ = try await RandomFixtures.addMovies([1], to: store)
        let model = RandomFixtures.model(store: store, defaults: defaults)
        await model.reload()
        model.pick()
        let titleID = try #require(model.card?.titleID)
        await model.close()
        #expect(try await RandomFixtures.isWatched(titleID, in: store))
    }

    @Test func theLanguageRowNamesEachLanguageOfTheAppInThatLanguage() throws {
        #expect(SettingsSheet.languageName(appLocalizations: ["en"]) == "English")

        // Ukrainian names itself in lower case. The row shows that name with a capital
        // letter, and not the English name "Ukrainian".
        let ukrainian = SettingsSheet.languageName(appLocalizations: ["uk", "en"])
        let ownName = try #require(Locale(identifier: "uk").localizedString(forLanguageCode: "uk"))
        #expect(ukrainian.lowercased(with: Locale(identifier: "uk")) == ownName)
        #expect(ukrainian.first?.isUppercase == true)
        #expect(ukrainian != "Ukrainian")
    }

    @Test func theLanguageRowNamesTheMostPreferredLanguage() {
        #expect(SettingsSheet.languageName(appLocalizations: ["en", "uk"]) == "English")
    }

    /// The switch of the automatic mark toggle on a settings sheet whose random settings
    /// are stored in `defaults`, drawn in a window the size of the screen, and that window.
    /// The sheet has one switch. The caller hides the window when its test ends.
    private static func automaticMarkSwitch(defaults: UserDefaults) async throws -> (UIWindow, UISwitch) {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let host = UIHostingController(rootView: SettingsSheet(
            transfer: .preview(),
            randomSettings: RandomSettings(defaults: defaults)
        ))
        window.rootViewController = host
        window.isHidden = false
        try await Task.sleep(for: .milliseconds(500))
        let switches = Self.switches(in: window)
        try #require(switches.count == 1, "the sheet shows \(switches.count) switches, not one")
        return (window, switches[0])
    }

    private static func switches(in view: UIView) -> [UISwitch] {
        if let toggle = view as? UISwitch { return [toggle] }
        return view.subviews.flatMap { switches(in: $0) }
    }
}
