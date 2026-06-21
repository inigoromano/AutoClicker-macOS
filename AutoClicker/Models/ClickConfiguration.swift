import CoreGraphics
import Foundation

enum ClickButton: String, Codable, CaseIterable, Identifiable, Sendable {
    case left
    case right

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum ClickTargetMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case currentPointer
    case fixedPosition

    var id: String { rawValue }

    var title: String {
        switch self {
        case .currentPointer: "Current Pointer"
        case .fixedPosition: "Fixed Position"
        }
    }
}

enum RunLimit: Codable, Equatable, Sendable {
    case unlimited
    case fixed(Int)

    var isUnlimited: Bool {
        if case .unlimited = self { return true }
        return false
    }

    var fixedCount: Int {
        if case let .fixed(count) = self { return count }
        return 100
    }
}

enum SpeedUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case milliseconds
    case clicksPerSecond

    var id: String { rawValue }

    var title: String {
        switch self {
        case .milliseconds: "Interval (ms)"
        case .clicksPerSecond: "Clicks / second"
        }
    }
}

struct CodablePoint: Codable, Equatable, Sendable {
    var x: Double
    var y: Double

    init(_ point: CGPoint) {
        x = point.x
        y = point.y
    }

    var cgPoint: CGPoint {
        CGPoint(x: x, y: y)
    }
}

struct ClickConfiguration: Codable, Equatable, Sendable {
    static let minimumIntervalMilliseconds = 1.0
    static let maximumIntervalMilliseconds = 60_000.0
    static let maximumClickCount = 9_999_999

    var button: ClickButton = .left
    var targetMode: ClickTargetMode = .currentPointer
    var intervalMilliseconds = 100.0
    var runLimit: RunLimit = .unlimited
    var fixedPoint: CodablePoint?
    var hotKey = HotKeyConfiguration()

    var clicksPerSecond: Double {
        1_000 / intervalMilliseconds
    }

    func validationErrors(
        activeDisplayBounds: [CGRect] = DisplayGeometry.activeDisplayBounds()
    ) -> [String] {
        var errors: [String] = []

        if !intervalMilliseconds.isFinite
            || !(Self.minimumIntervalMilliseconds...Self.maximumIntervalMilliseconds)
                .contains(intervalMilliseconds) {
            errors.append("The interval must be between 1 ms and 60 seconds.")
        }

        if case let .fixed(count) = runLimit,
           !(1...Self.maximumClickCount).contains(count) {
            errors.append("The click count must be between 1 and 9,999,999.")
        }

        if targetMode == .fixedPosition {
            guard let fixedPoint else {
                errors.append("Choose a fixed click position.")
                return errors
            }

            if !DisplayGeometry.contains(fixedPoint.cgPoint, in: activeDisplayBounds) {
                errors.append("The fixed position is not on an active display.")
            }
        }

        if hotKey.modifiers.isEmpty {
            errors.append("The global shortcut must include at least one modifier key.")
        }

        return errors
    }
}

enum DisplayGeometry {
    static func activeDisplayBounds() -> [CGRect] {
        var displayCount: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &displayCount) == .success,
              displayCount > 0 else {
            return []
        }

        var displays = Array(repeating: CGDirectDisplayID(), count: Int(displayCount))
        guard CGGetActiveDisplayList(displayCount, &displays, &displayCount) == .success else {
            return []
        }

        return displays.prefix(Int(displayCount)).map(CGDisplayBounds)
    }

    static func contains(_ point: CGPoint, in bounds: [CGRect] = activeDisplayBounds()) -> Bool {
        bounds.contains { $0.contains(point) }
    }
}
