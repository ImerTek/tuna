import XCTest

@MainActor
final class TunaUITests: XCTestCase {
    private func launch(playing script: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-samplePluck", script]
        app.launch()
        return app
    }

    func testRecognizesAPluckedStringWithNothingToTap() {
        let app = launch(playing: "110")
        let string = app.staticTexts["string"]
        XCTAssertTrue(string.waitForExistence(timeout: 10))
        XCTAssertEqual(string.label, "A")
        XCTAssertTrue(app.staticTexts["In tune"].waitForExistence(timeout: 10))
    }

    func testAsksWhichStringWhenUnsureAndKeepsToTheAnswer() {
        // C, which could be A too high or D too low.
        let app = launch(playing: "130.8")
        XCTAssertTrue(app.staticTexts["Which string is this?"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["string"].exists)
        XCTAssertTrue(app.buttons["D"].exists)
        app.buttons["A"].tap()
        XCTAssertTrue(app.buttons["A"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["string"].label, "A")
        XCTAssertEqual(app.staticTexts["guidance"].label, "Loosen a lot")
    }

    func testRemembersTheViewingAngle() throws {
        var app = launch(playing: "silence")
        XCTAssertTrue(app.sliders["Viewing angle"].waitForExistence(timeout: 10))
        // The slider may start anywhere, because it's remembered from the last run.
        try dragViewingAngle(to: 1.5, in: app)
        XCTAssertEqual(try viewingAngle(in: app), 25)
        // Up looks from higher above the water.
        try dragViewingAngle(to: 0.4, in: app)
        let raised = try viewingAngle(in: app)
        XCTAssertGreaterThan(raised, 40)
        app.terminate()

        app = launch(playing: "silence")
        XCTAssertTrue(app.sliders["Viewing angle"].waitForExistence(timeout: 10))
        XCTAssertEqual(try viewingAngle(in: app), raised)
    }

    private func viewingAngle(in app: XCUIApplication) throws -> Double {
        let value = try XCTUnwrap(app.sliders["Viewing angle"].value as? String)
        return try XCTUnwrap(Double(value.replacingOccurrences(of: " degrees", with: "")))
    }

    /// - Parameter position: from 0 at the top of the slider to 1 at the bottom.
    private func dragViewingAngle(to position: Double, in app: XCUIApplication) throws {
        let slider = app.sliders["Viewing angle"]
        // It only moves when dragged by its handle, which stops a little short of each end.
        let handle = 0.9 - 0.8 * (try viewingAngle(in: app) - 25) / 45
        slider.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: handle)).press(
            forDuration: 0.1,
            thenDragTo: slider.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: position))
        )
    }

    func testSaysWhatIsWrongWithTheMicrophone() {
        var app = launch(playing: "denied")
        XCTAssertTrue(app.buttons["Open Settings"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["status"].label.contains("needs the microphone"))
        app.terminate()

        app = launch(playing: "busy")
        XCTAssertTrue(app.staticTexts["status"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["status"].label.contains("busy"))
    }
}
