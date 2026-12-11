import XCTest

final class FitnessUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    @MainActor
    func testCreateAndReopenAfterRelaunch() {
        let app = XCUIApplication(bundleIdentifier: "dev.aevula.Fitness")
        app.launch()
        let previousCount = app.cells.count
        let previousIDs = Set(app.buttons.allElementsBoundByIndex.map(\.identifier).filter { $0.hasPrefix("workout-") })

        let createButton = app.buttons["Создать занятие"]
        XCTAssertTrue(createButton.waitForExistence(timeout: 5))
        createButton.tap()
        XCTAssertTrue(app.navigationBars["Новое занятие"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()

        let newRow = app.cells.element(boundBy: previousCount)
        XCTAssertTrue(newRow.waitForExistence(timeout: 5))
        let savedRows = app.cells.allElementsBoundByIndex
        XCTAssertEqual(savedRows.count, previousCount + 1)
        let createdRows = app.buttons.allElementsBoundByIndex.filter {
            $0.identifier.hasPrefix("workout-") && !previousIDs.contains($0.identifier)
        }
        XCTAssertEqual(createdRows.count, 1)
        XCTAssertFalse(createdRows[0].identifier.isEmpty)
        createdRows[0].tap()
        XCTAssertTrue(app.navigationBars["Новое занятие"].waitForExistence(timeout: 5))
    }
}
