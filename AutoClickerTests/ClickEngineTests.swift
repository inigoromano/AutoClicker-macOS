import CoreGraphics
import XCTest
@testable import AutoClicker

final class ClickEngineTests: XCTestCase {
    func testFiniteRunPostsExactClickCount() {
        let postedClicks = LockedCounter()
        let stopped = expectation(description: "Engine stopped")

        let engine = ClickEngine(
            postClick: { _, _ in
                postedClicks.increment()
                return true
            },
            permissionCheck: { true },
            pointerLocation: { CGPoint(x: 10, y: 10) },
            pointValidator: { _ in true }
        )

        var configuration = ClickConfiguration()
        configuration.intervalMilliseconds = 1
        configuration.runLimit = .fixed(3)

        engine.start(
            configuration: configuration,
            onClick: { _ in },
            onStop: { reason in
                XCTAssertEqual(reason, .completed)
                stopped.fulfill()
            }
        )

        wait(for: [stopped], timeout: 1)
        XCTAssertEqual(postedClicks.value, 3)
    }

    func testInvalidFixedPointStopsBeforePosting() {
        let postedClicks = LockedCounter()
        let stopped = expectation(description: "Engine stopped")

        let engine = ClickEngine(
            postClick: { _, _ in
                postedClicks.increment()
                return true
            },
            permissionCheck: { true },
            pointerLocation: { nil },
            pointValidator: { _ in false }
        )

        var configuration = ClickConfiguration()
        configuration.intervalMilliseconds = 1
        configuration.targetMode = .fixedPosition
        configuration.fixedPoint = CodablePoint(CGPoint(x: 100, y: 100))

        engine.start(
            configuration: configuration,
            onClick: { _ in },
            onStop: { reason in
                XCTAssertEqual(reason, .invalidFixedPosition)
                stopped.fulfill()
            }
        )

        wait(for: [stopped], timeout: 1)
        XCTAssertEqual(postedClicks.value, 0)
    }

    func testManualStopCancelsUnlimitedRun() {
        let stopped = expectation(description: "Engine stopped")
        let engine = ClickEngine(
            postClick: { _, _ in true },
            permissionCheck: { true },
            pointerLocation: { CGPoint(x: 10, y: 10) },
            pointValidator: { _ in true }
        )

        var configuration = ClickConfiguration()
        configuration.intervalMilliseconds = 1
        configuration.runLimit = .unlimited

        engine.start(
            configuration: configuration,
            onClick: { count in
                if count == 2 {
                    engine.stop()
                }
            },
            onStop: { reason in
                XCTAssertEqual(reason, .manual)
                stopped.fulfill()
            }
        )

        wait(for: [stopped], timeout: 1)
    }
}

private final class LockedCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    var value: Int {
        lock.withLock { count }
    }

    func increment() {
        lock.withLock { count += 1 }
    }
}

private extension NSLock {
    func withLock<T>(_ body: () throws -> T) rethrows -> T {
        lock()
        defer { unlock() }
        return try body()
    }
}
