import Foundation
import XCTest
@testable import AutoClicker

final class ConfigurationStoreTests: XCTestCase {
    func testRoundTripsPreferences() throws {
        let suiteName = "ConfigurationStoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = ConfigurationStore(defaults: defaults, key: "test")
        var preferences = StoredPreferences.defaults
        preferences.configuration.button = .right
        preferences.configuration.intervalMilliseconds = 4
        preferences.configuration.runLimit = .fixed(42)
        preferences.speedUnit = .clicksPerSecond

        store.save(preferences)

        XCTAssertEqual(store.load(), preferences)
    }

    func testReturnsDefaultsForCorruptData() throws {
        let suiteName = "ConfigurationStoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(Data("not-json".utf8), forKey: "test")

        let store = ConfigurationStore(defaults: defaults, key: "test")
        XCTAssertEqual(store.load(), .defaults)
    }
}
