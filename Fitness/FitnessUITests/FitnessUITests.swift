import XCTest

final class FitnessUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    @MainActor
    private func makeApp() -> XCUIApplication {
        let app = XCUIApplication(bundleIdentifier: "dev.aevula.Fitness")
        app.launchEnvironment["FITNESS_UI_TEST_STORE"] = UUID().uuidString
        return app
    }

    @MainActor
    func testCreateAndReopenAfterRelaunch() {
        let app = makeApp()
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
        let app = makeApp()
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
        let app = makeApp()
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

    @MainActor
    func testCreateExerciseFromEmptyPickerAndReuseAfterRelaunch() {
        let app = makeApp()
        let title = "Жим ногами"
        app.launch()

        let createWorkout = app.buttons["Создать занятие"]
        XCTAssertTrue(createWorkout.waitForExistence(timeout: 5))
        createWorkout.tap()
        let addExercise = app.buttons["Добавить упражнение"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: 5))
        addExercise.tap()

        let picker = app.navigationBars["Выбор упражнения"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        let emptyCatalog = app.staticTexts["В каталоге пока нет упражнений"]
        XCTAssertTrue(emptyCatalog.exists)
        let createExercise = picker.buttons["Создать упражнение"]
        XCTAssertTrue(createExercise.waitForExistence(timeout: 5))
        createExercise.tap()
        let prompt = app.alerts["Новое упражнение"]
        XCTAssertTrue(prompt.waitForExistence(timeout: 5))
        let confirm = prompt.buttons["Создать и добавить"]
        XCTAssertFalse(confirm.isEnabled)
        prompt.buttons["Отмена"].tap()
        XCTAssertTrue(emptyCatalog.waitForExistence(timeout: 5))

        createExercise.tap()
        XCTAssertTrue(prompt.waitForExistence(timeout: 5))
        let titleField = prompt.textFields["Название упражнения"]
        titleField.tap()
        titleField.typeText(title)
        confirm.tap()

        let workout = app.navigationBars["Новое занятие"]
        let exercise = app.buttons[title]
        XCTAssertTrue(workout.waitForExistence(timeout: 5))
        XCTAssertTrue(exercise.exists)

        app.terminate()
        app.launch()
        let firstWorkout = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workout-")).firstMatch
        XCTAssertTrue(firstWorkout.waitForExistence(timeout: 5))
        firstWorkout.tap()
        XCTAssertTrue(exercise.waitForExistence(timeout: 5))
        app.navigationBars["Новое занятие"].buttons.firstMatch.tap()

        app.buttons["Каталог"].tap()
        let catalog = app.navigationBars["Каталог"]
        XCTAssertTrue(catalog.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[title].exists)
        catalog.buttons.firstMatch.tap()

        createWorkout.tap()
        XCTAssertTrue(addExercise.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Упражнений пока нет"].exists)
        addExercise.tap()
        XCTAssertTrue(createExercise.waitForExistence(timeout: 5))
        exercise.tap()
        XCTAssertTrue(workout.waitForExistence(timeout: 5))
        XCTAssertTrue(exercise.exists)
    }

    @MainActor
    func testFailedExerciseCreationShowsErrorAndKeepsTitleForRetry() {
        let app = makeApp()
        let title = "Жим ногами"
        app.launch()
        app.buttons["Создать занятие"].tap()
        XCTAssertTrue(app.buttons["Добавить упражнение"].waitForExistence(timeout: 5))

        app.terminate()
        app.launchEnvironment["FITNESS_UI_TEST_READ_ONLY"] = "1"
        app.launch()
        let workout = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workout-")).firstMatch
        XCTAssertTrue(workout.waitForExistence(timeout: 5))
        workout.tap()
        app.buttons["Добавить упражнение"].tap()

        let picker = app.navigationBars["Выбор упражнения"]
        let createExercise = picker.buttons["Создать упражнение"]
        XCTAssertTrue(createExercise.waitForExistence(timeout: 5))
        createExercise.tap()
        let prompt = app.alerts["Новое упражнение"]
        XCTAssertTrue(prompt.waitForExistence(timeout: 5))
        let titleField = prompt.textFields["Название упражнения"]
        titleField.tap()
        titleField.typeText(title)
        prompt.buttons["Создать и добавить"].tap()

        let error = app.staticTexts["Не удалось добавить упражнение. Попробуйте ещё раз."]
        XCTAssertTrue(error.waitForExistence(timeout: 5))
        XCTAssertTrue(error.isHittable)
        XCTAssertTrue(picker.exists)
        XCTAssertTrue(app.staticTexts["В каталоге пока нет упражнений"].exists)

        createExercise.tap()
        XCTAssertTrue(prompt.waitForExistence(timeout: 5))
        XCTAssertEqual(titleField.value as? String, title)
        XCTAssertTrue(prompt.buttons["Создать и добавить"].isEnabled)
    }
}
