// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Foundation
import Testing
@testable import Rameno

/// The text of the title sheet in the app's String Catalog: the cast as one line after
/// one label, and the buttons with what VoiceOver reads for them, in English and
/// Ukrainian. The tests compare the two languages, so they hold no Ukrainian text.
@Suite struct TitleSheetTextTests {
    private static let castKey = "Cast: %@"

    @Test func englishCastLineNamesEveryActorAfterOneLabel() throws {
        #expect(try Self.castLine(language: "en", names: "Ada Example, Bo Sample") == "Cast: Ada Example, Bo Sample")
    }

    @Test func ukrainianCastLineIsTranslatedAndKeepsTheNames() throws {
        let english = try Self.castLine(language: "en", names: "Ada Example")
        let ukrainian = try Self.castLine(language: "uk", names: "Ada Example")
        #expect(ukrainian != english)
        #expect(ukrainian.hasSuffix(": Ada Example"))
    }

    @Test(arguments: [
        "Add",
        "In folder",
        "Watched",
        "Marks the title as watched",
        "Marks the title as not watched",
    ])
    func buttonTextIsTranslatedIntoUkrainian(key: String) throws {
        let english = try Self.text(language: "en", key: key)
        let ukrainian = try Self.text(language: "uk", key: key)
        #expect(english == key)
        #expect(!ukrainian.isEmpty)
        #expect(ukrainian != english)
    }

    /// The cast line as the app's bundle formats it in one language. The tests run hosted
    /// in the app, so the main bundle is the app's.
    private static func castLine(language: String, names: String) throws -> String {
        String(format: try text(language: language, key: castKey), locale: Locale(identifier: language), names)
    }

    /// The text of `key` in one language of the app's bundle.
    private static func text(language: String, key: String) throws -> String {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        return bundle.localizedString(forKey: key, value: nil, table: nil)
    }
}
