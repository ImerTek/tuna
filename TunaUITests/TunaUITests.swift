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
    }
}
