import XCTest

final class WorkoutTimestampsUITests: XCTestCase {
    @MainActor
    func testStartCancelFinishAndEditSetAfterRelaunch() {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.aevula.Fitness")
        app.launchEnvironment["FITNESS_UI_TEST_STORE"] = UUID().uuidString
        app.launchArguments = ["-AppleLocale", "en_US"]
        app.launch()

        app.buttons["Создать занятие"].tap()
        let workout = app.navigationBars["Новое занятие"]
        XCTAssertTrue(workout.waitForExistence(timeout: 5))
        let scheduledDay = app.staticTexts["workout-day"]
        let day = scheduledDay.label
        let start = app.buttons["Начать занятие"]
        let finish = app.buttons["Завершить занятие"]
        let started = app.staticTexts["workout-started-at"]
        let finished = app.staticTexts["workout-finished-at"]
        let savedWorkout = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workout-")).firstMatch
        let addExercise = app.buttons["Добавить упражнение"]
        let exercise = app.buttons["Жим ногами"]
        let set = app.buttons["План: — кг · — повт., Факт: не записан"]

        XCTAssertTrue(start.exists)
        XCTAssertFalse(finish.exists)
        XCTAssertFalse(started.exists)
        XCTAssertFalse(finished.exists)

        addExercise.tap()
        app.buttons["Создать упражнение"].tap()
        let prompt = app.alerts["Новое упражнение"]
        let title = prompt.textFields["Название упражнения"]
        title.tap()
        title.typeText("Жим ногами")
        prompt.buttons["Создать и добавить"].tap()
        exercise.tap()
        app.buttons["Добавить подход"].tap()
        app.buttons["Сохранить"].tap()
        XCTAssertTrue(set.waitForExistence(timeout: 5))
        app.navigationBars["Жим ногами"].buttons.firstMatch.tap()

        start.tap()
        XCTAssertTrue(started.waitForExistence(timeout: 5))
        let startLabel = started.label
        XCTAssertFalse(start.exists)
        XCTAssertTrue(finish.exists)
        XCTAssertFalse(finished.exists)

        let confirmation = app.alerts["Завершить занятие?"]
        finish.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Отмена"].tap()
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        XCTAssertFalse(finished.exists)

        app.terminate()
        app.launch()
        XCTAssertTrue(savedWorkout.waitForExistence(timeout: 5))
        savedWorkout.tap()
        XCTAssertEqual(started.label, startLabel)
        XCTAssertTrue(finish.exists)
        XCTAssertFalse(finished.exists)

        finish.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Завершить"].tap()
        XCTAssertTrue(finished.waitForExistence(timeout: 5))
        let finishLabel = finished.label
        XCTAssertFalse(finish.exists)

        app.terminate()
        app.launch()
        XCTAssertTrue(savedWorkout.waitForExistence(timeout: 5))
        savedWorkout.tap()
        XCTAssertEqual(scheduledDay.label, day)
        XCTAssertEqual(started.label, startLabel)
        XCTAssertEqual(finished.label, finishLabel)
        XCTAssertFalse(start.exists)
        XCTAssertFalse(finish.exists)
        XCTAssertTrue(addExercise.exists)

        exercise.tap()
        XCTAssertTrue(set.waitForExistence(timeout: 5))
        set.tap()
        let weight = app.textFields["actualWeight"]
        weight.tap()
        weight.typeText("92")
        app.buttons["Сохранить"].tap()
        XCTAssertTrue(app.buttons["План: — кг · — повт., Факт: 92 кг · — повт."].waitForExistence(timeout: 5))
    }

    @MainActor
    func testFailedTimestampSavesKeepTheAvailableActions() {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.aevula.Fitness")
        app.launchEnvironment["FITNESS_UI_TEST_STORE"] = UUID().uuidString
        app.launch()
        app.buttons["Создать занятие"].tap()
        let start = app.buttons["Начать занятие"]
        let finish = app.buttons["Завершить занятие"]
        let started = app.staticTexts["workout-started-at"]
        let finished = app.staticTexts["workout-finished-at"]
        let savedWorkout = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workout-")).firstMatch
        let saveError = app.alerts["Не удалось сохранить время занятия"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))

        app.terminate()
        app.launchEnvironment["FITNESS_UI_TEST_READ_ONLY"] = "1"
        app.launch()
        savedWorkout.tap()
        start.tap()
        XCTAssertTrue(saveError.waitForExistence(timeout: 5))
        saveError.buttons["Понятно"].tap()
        XCTAssertTrue(start.exists)
        XCTAssertFalse(started.exists)
        XCTAssertFalse(finish.exists)

        app.terminate()
        app.launchEnvironment["FITNESS_UI_TEST_READ_ONLY"] = nil
        app.launch()
        savedWorkout.tap()
        start.tap()
        XCTAssertTrue(started.waitForExistence(timeout: 5))
        let startLabel = started.label

        app.terminate()
        app.launchEnvironment["FITNESS_UI_TEST_READ_ONLY"] = "1"
        app.launch()
        savedWorkout.tap()
        finish.tap()
        app.alerts["Завершить занятие?"].buttons["Завершить"].tap()
        XCTAssertTrue(saveError.waitForExistence(timeout: 5))
        saveError.buttons["Понятно"].tap()
        XCTAssertTrue(finish.exists)
        XCTAssertFalse(finished.exists)
        XCTAssertEqual(started.label, startLabel)
    }
}
