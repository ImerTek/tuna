import XCTest

final class TunaUITests: XCTestCase {
    @MainActor
    func testRecognizesAPluckedStringWithNothingToTap() {
        let app = XCUIApplication()
        app.launchArguments = ["-samplePluck", "110"]
        app.launch()
        let string = app.staticTexts["string"]
        XCTAssertTrue(string.waitForExistence(timeout: 10))
        XCTAssertEqual(string.label, "String 5: A")
        XCTAssertTrue(app.staticTexts["In tune"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testAsksWhichStringWhenUnsureAndKeepsToTheAnswer() {
        let app = XCUIApplication()
        // C, which could be A too high or D too low.
        app.launchArguments = ["-samplePluck", "130.8"]
        app.launch()
        let string = app.staticTexts["string"]
        XCTAssertTrue(string.waitForExistence(timeout: 10))
        XCTAssertEqual(string.label, "A or D")
        XCTAssertEqual(app.staticTexts["guidance"].label, "Which string is this?")
        XCTAssertTrue(app.buttons["D"].exists)
        app.buttons["A"].tap()
        XCTAssertTrue(app.buttons["A"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(string.label, "String 5: A")
        XCTAssertEqual(app.staticTexts["guidance"].label, "Loosen a lot")
    }
}
