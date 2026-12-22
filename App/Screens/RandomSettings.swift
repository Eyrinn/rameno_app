// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import Core
import Foundation
import os

/// What the random screen stores on this device: the chosen filters, whether closing the
/// card marks its title watched, and the last pick, which Home shows.
///
/// All three live in `UserDefaults`. They are preferences of this device and are never synced.
struct RandomSettings: @unchecked Sendable {
    /// The key the filters are stored under, as JSON.
    static let filtersKey = "random.filters"
    /// The key the automatic watched mark flag is stored under. While nothing is stored
    /// under it, `automaticMarkDefault` applies.
    static let automaticMarkKey = "random.automaticWatchedMark"
    /// The automatic watched mark is on until the person turns it off.
    static let automaticMarkDefault = true
    /// The key the last pick is stored under, as the raw value of its title id.
    static let lastPickKey = "random.lastPick"

    // `UserDefaults` is documented as thread-safe, which is why this type can be Sendable.
    let defaults: UserDefaults
    private let logger = Logger(subsystem: "app.rameno.ios", category: "RandomSettings")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// The stored filters, or no filter when none are stored or they cannot be read.
    var filters: PickFilters {
        get {
            guard let data = defaults.data(forKey: Self.filtersKey) else { return .none }
            do {
                return try JSONDecoder().decode(PickFilters.self, from: data)
            } catch {
                logger.error("Could not read the stored random filters: \(String(describing: error), privacy: .public)")
                return .none
            }
        }
        nonmutating set {
            do {
                defaults.set(try JSONEncoder().encode(newValue), forKey: Self.filtersKey)
            } catch {
                logger.error("Could not store the random filters: \(String(describing: error), privacy: .public)")
            }
        }
    }

    /// Whether closing the card, or a long stay in the background with the card open,
    /// marks the title on the card watched.
    var marksWatchedAutomatically: Bool {
        get { defaults.object(forKey: Self.automaticMarkKey) as? Bool ?? Self.automaticMarkDefault }
        nonmutating set { defaults.set(newValue, forKey: Self.automaticMarkKey) }
    }

    /// The title the card showed when it last closed: the last pick, which Home shows. Nil
    /// when none is stored, or when the stored value is not a title id.
    var lastPick: TitleID? {
        get { defaults.string(forKey: Self.lastPickKey).flatMap(TitleID.init(rawValue:)) }
        nonmutating set {
            if let newValue {
                defaults.set(newValue.rawValue, forKey: Self.lastPickKey)
            } else {
                defaults.removeObject(forKey: Self.lastPickKey)
            }
        }
    }
}
