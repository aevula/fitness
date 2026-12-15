import XCTest

final class ExpectedValuesUITests: XCTestCase {
    @MainActor
    func testAddEditCancelDeleteAndReopenExpectedValues() {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.aevula.Fitness")
        app.launchEnvironment["FITNESS_UI_TEST_STORE"] = UUID().uuidString
        app.launchArguments = ["-AppleLocale", "en_US"]
        app.launch()

        let exercise = app.buttons["Жим ногами"]
        app.buttons["Создать занятие"].tap()
        app.buttons["Добавить упражнение"].tap()
        app.buttons["Создать упражнение"].tap()
        let prompt = app.alerts["Новое упражнение"]
        let title = prompt.textFields["Название упражнения"]
        title.tap()
        title.typeText("Жим ногами")
        prompt.buttons["Создать и добавить"].tap()
        exercise.tap()

        let add = app.buttons["Добавить подход"]
        let weight = app.textFields["expectedWeight"]
        let repetitions = app.textFields["expectedRepetitions"]
        let save = app.buttons["Сохранить"]
        let cancel = app.buttons["Отмена"]
        let decimal = app.buttons["План: 92.5 кг · — повт., Факт: не записан"]
        let empty = app.buttons["План: — кг · — повт., Факт: не записан"]
        let zero = app.buttons["План: 0 кг · 0 повт., Факт: не записан"]

        XCTAssertTrue(app.staticTexts["Подходы"].waitForExistence(timeout: 5))
        XCTAssertFalse(empty.exists)
        add.tap()
        weight.tap()
        weight.typeText("92,5")
        save.tap()
        XCTAssertTrue(decimal.waitForExistence(timeout: 5))

        add.tap()
        save.tap()
        XCTAssertTrue(empty.waitForExistence(timeout: 5))

        add.tap()
        weight.tap()
        weight.typeText("0")
        repetitions.tap()
        repetitions.typeText("0")
        save.tap()
        XCTAssertTrue(zero.waitForExistence(timeout: 5))

        decimal.tap()
        XCTAssertEqual(weight.value as? String, "92.5")
        repetitions.tap()
        repetitions.typeText("4.5")
        save.tap()
        XCTAssertTrue(app.staticTexts["Введите целое неотрицательное число повторений."].exists)
        cancel.tap()
        XCTAssertTrue(decimal.waitForExistence(timeout: 5))

        decimal.tap()
        repetitions.tap()
        repetitions.typeText("12")
        save.tap()
        let edited = app.buttons["План: 92.5 кг · 12 повт., Факт: не записан"]
        XCTAssertTrue(edited.waitForExistence(timeout: 5))

        empty.tap()
        weight.tap()
        weight.typeText("95.25")
        save.tap()
        let filledEmpty = app.buttons["План: 95.25 кг · — повт., Факт: не записан"]
        XCTAssertTrue(filledEmpty.waitForExistence(timeout: 5))

        zero.tap()
        weight.coordinate(withNormalizedOffset: CGVector(dx: 0.995, dy: 0.5)).tap()
        weight.typeText(XCUIKeyboardKey.delete.rawValue)
        save.tap()
        let zeroRepetitions = app.buttons["План: — кг · 0 повт., Факт: не записан"]
        XCTAssertTrue(zeroRepetitions.waitForExistence(timeout: 5))

        filledEmpty.tap()
        app.buttons["Удалить подход"].tap()
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        XCTAssertFalse(filledEmpty.exists)
        XCTAssertLessThan(edited.frame.minY, zeroRepetitions.frame.minY)

        app.terminate()
        app.launch()
        let savedWorkout = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workout-")).firstMatch
        XCTAssertTrue(savedWorkout.waitForExistence(timeout: 5))
        savedWorkout.tap()
        exercise.tap()
        XCTAssertTrue(edited.waitForExistence(timeout: 5))
        XCTAssertTrue(zeroRepetitions.exists)
        XCTAssertFalse(filledEmpty.exists)
        XCTAssertLessThan(edited.frame.minY, zeroRepetitions.frame.minY)
    }
}
