import Foundation

struct StoredPreferences: Codable, Equatable {
    var configuration: ClickConfiguration
    var speedUnit: SpeedUnit

    static let defaults = StoredPreferences(
        configuration: ClickConfiguration(),
        speedUnit: .milliseconds
    )
}
