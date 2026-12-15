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

    @MainActor
    func testCreateCatalogExerciseAndOpenAfterRelaunch() {
        let app = XCUIApplication(bundleIdentifier: "dev.aevula.Fitness")
        let title = "Тестовое упражнение \(UUID().uuidString)"
        app.launch()

        let catalogButton = app.buttons["Каталог"]
        XCTAssertTrue(catalogButton.waitForExistence(timeout: 5))
        catalogButton.tap()
        XCTAssertTrue(app.navigationBars["Каталог"].waitForExistence(timeout: 5))

        let createButton = app.buttons["Создать упражнение"]
        XCTAssertTrue(createButton.waitForExistence(timeout: 5))
        createButton.tap()
        let prompt = app.alerts["Новое упражнение"]
        XCTAssertTrue(prompt.waitForExistence(timeout: 5))
        prompt.textFields["Название упражнения"].tap()
        prompt.textFields["Название упражнения"].typeText(title)
        prompt.buttons["Создать"].tap()
        XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        app.buttons["Каталог"].tap()
        let savedExercise = app.staticTexts[title]
        XCTAssertTrue(savedExercise.waitForExistence(timeout: 5))
        savedExercise.tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Не указано"].firstMatch.exists)
    }

    @MainActor
    func testAddCatalogExerciseToWorkoutAndOpenAfterRelaunch() {
        let app = XCUIApplication(bundleIdentifier: "dev.aevula.Fitness")
        let title = "000 \(UUID().uuidString)"
        app.launch()
        let previousIDs = Set(app.buttons.allElementsBoundByIndex.map(\.identifier).filter { $0.hasPrefix("workout-") })

        app.buttons["Каталог"].tap()
        app.buttons["Создать упражнение"].tap()
        let prompt = app.alerts["Новое упражнение"]
        XCTAssertTrue(prompt.waitForExistence(timeout: 5))
        let titleField = prompt.textFields["Название упражнения"]
        titleField.tap()
        titleField.typeText(title)
        prompt.buttons["Создать"].tap()
        XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5))
        app.navigationBars["Каталог"].buttons.firstMatch.tap()

        app.buttons["Создать занятие"].tap()
        let workout = app.navigationBars["Новое занятие"]
        XCTAssertTrue(workout.waitForExistence(timeout: 5))
        let add = app.buttons["Добавить упражнение"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()

        let picker = app.navigationBars["Выбор упражнения"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        app.buttons["Сведения об упражнении \(title)"].tap()
        let catalogDetail = app.navigationBars[title]
        XCTAssertTrue(catalogDetail.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Техника выполнения"].exists)
        catalogDetail.buttons.firstMatch.tap()
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        picker.buttons.firstMatch.tap()
        XCTAssertTrue(workout.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Упражнений пока нет"].exists)

        add.tap()
        app.buttons[title].tap()
        XCTAssertTrue(workout.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons[title].exists)

        app.terminate()
        app.launch()
        let createdRows = app.buttons.allElementsBoundByIndex.filter {
            $0.identifier.hasPrefix("workout-") && !previousIDs.contains($0.identifier)
        }
        XCTAssertEqual(createdRows.count, 1)
        createdRows[0].tap()

        let savedExercise = app.buttons[title]
        XCTAssertTrue(savedExercise.waitForExistence(timeout: 5))
        savedExercise.tap()
        XCTAssertTrue(catalogDetail.waitForExistence(timeout: 5))
        app.buttons["Сведения из каталога"].tap()
        XCTAssertTrue(app.staticTexts["Техника выполнения"].waitForExistence(timeout: 5))
    }
}
