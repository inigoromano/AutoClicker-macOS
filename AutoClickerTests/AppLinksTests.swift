import XCTest
@testable import AutoClicker

final class AppLinksTests: XCTestCase {
    func testDeveloperWebsiteUsesExpectedSecureDestination() {
        XCTAssertEqual(AppLinks.developerWebsite.absoluteString, "https://inigoromano.dev")
        XCTAssertEqual(AppLinks.developerWebsite.scheme, "https")
    }

    func testFeedbackBoardUsesExpectedSecureDestination() {
        XCTAssertEqual(
            AppLinks.feedbackBoard.absoluteString,
            "https://inigoromano.canny.io/macos-autoclicker-feedback"
        )
        XCTAssertEqual(AppLinks.feedbackBoard.scheme, "https")
    }
}
