import CoreGraphics
import XCTest
@testable import AutoClicker

final class ClickConfigurationTests: XCTestCase {
    func testDefaultConfigurationIsValid() {
        let configuration = ClickConfiguration()
        XCTAssertTrue(configuration.validationErrors(activeDisplayBounds: [.infinite]).isEmpty)
    }

    func testIntervalAndClicksPerSecondConversion() {
        var configuration = ClickConfiguration()
        configuration.intervalMilliseconds = 2
        XCTAssertEqual(configuration.clicksPerSecond, 500, accuracy: 0.0001)
    }

    func testRejectsOutOfRangeIntervalAndCount() {
        var configuration = ClickConfiguration()
        configuration.intervalMilliseconds = 0.5
        configuration.runLimit = .fixed(10_000_000)

        let errors = configuration.validationErrors(activeDisplayBounds: [.infinite])
        XCTAssertEqual(errors.count, 2)
    }

    func testFixedPositionMustBeOnAnActiveDisplay() {
        var configuration = ClickConfiguration()
        configuration.targetMode = .fixedPosition
        configuration.fixedPoint = CodablePoint(CGPoint(x: 900, y: 900))

        let displays = [CGRect(x: 0, y: 0, width: 500, height: 500)]
        XCTAssertTrue(configuration.validationErrors(activeDisplayBounds: displays)
            .contains("The fixed position is not on an active display."))
    }

    func testHotKeyRequiresModifier() {
        var configuration = ClickConfiguration()
        configuration.hotKey.modifiers = []

        XCTAssertTrue(configuration.validationErrors(activeDisplayBounds: [.infinite])
            .contains("The global shortcut must include at least one modifier key."))
    }
}
