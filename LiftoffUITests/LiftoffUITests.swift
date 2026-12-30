import XCTest

final class LiftoffUITests: XCTestCase {
    @MainActor
    func testCustomWorkout() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-ui-testing"]
        app.launch()
        func tap(_ title: String) {
            let button = app.buttons[title].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 8), title)
            button.tap()
        }
        tap("Start workout")
        tap("picker.custom")
        XCTAssertTrue(app.staticTexts["Choose your first lift"].waitForExistence(timeout: 5))
        tap("Add exercise")
        let lift = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Barbell Back Squat'")).firstMatch
        XCTAssertTrue(lift.waitForExistence(timeout: 5))
        lift.tap()
        tap("Add set")
        tap("Remove last")
        tap("Remove exercise")
        tap("Remove")
        XCTAssertTrue(app.staticTexts["Choose your first lift"].waitForExistence(timeout: 5))
        tap("Discard workout")
        tap("Discard")
        XCTAssertTrue(app.buttons["Start Push Day"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testWorkout() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-ui-testing"]
        app.launch()
        func tap(_ title: String) {
            let button = app.buttons[title].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 8), title)
            button.tap()
        }
        tap("Start Push Day")
        tap("Complete set")
        tap("Minimize")
        tap("Resume workout")
        tap("Finish")
        tap("Finish workout")
        XCTAssertTrue(app.staticTexts["+20 XP"].waitForExistence(timeout: 5))
        tap("Done")
        tap("Profile")
        app.swipeUp()
        let row = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Push Day'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        tap("Repeat workout")
        XCTAssertTrue(app.buttons["Complete set"].firstMatch.waitForExistence(timeout: 5))
    }
}
