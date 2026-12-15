import XCTest

final class ActualValuesUITests: XCTestCase {
    @MainActor
    func testRecordCorrectAndReopenActualValues() {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "dev.aevula.Fitness")
        app.launchEnvironment["FITNESS_UI_TEST_STORE"] = UUID().uuidString
        app.launchArguments = ["-AppleLocale", "en_US"]
        app.launch()

        app.buttons["Создать занятие"].tap()
        app.buttons["Добавить упражнение"].tap()
        app.buttons["Создать упражнение"].tap()
        let prompt = app.alerts["Новое упражнение"]
        let title = prompt.textFields["Название упражнения"]
        title.tap()
        title.typeText("Жим ногами")
        prompt.buttons["Создать и добавить"].tap()
        app.buttons["Жим ногами"].tap()

        let add = app.buttons["Добавить подход"]
        let save = app.buttons["Сохранить"]
        let plannedWeight = app.textFields["expectedWeight"]
        let plannedRepetitions = app.textFields["expectedRepetitions"]
        let actualWeight = app.textFields["actualWeight"]
        let actualRepetitions = app.textFields["actualRepetitions"]
        let completeAsPlanned = app.buttons["Выполнено по плану"]

        add.tap()
        XCTAssertTrue(actualWeight.exists)
        plannedWeight.tap()
        plannedWeight.typeText("92")
        plannedRepetitions.tap()
        plannedRepetitions.typeText("15")
        actualWeight.tap()
        actualWeight.typeText("92")
        actualRepetitions.tap()
        actualRepetitions.typeText("12")
        save.tap()

        let first = app.buttons["План: 92 кг · 15 повт., Факт: 92 кг · 12 повт."]
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        add.tap()
        plannedWeight.tap()
        plannedWeight.typeText("92")
        plannedRepetitions.tap()
        plannedRepetitions.typeText("15")
        save.tap()
        add.tap()
        save.tap()
        XCTAssertTrue(app.staticTexts["Выполнено 1 из 3"].waitForExistence(timeout: 5))
        completeAsPlanned.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Выполнено 2 из 3"].waitForExistence(timeout: 5))
        let doneAsPlanned = app.buttons["План: 92 кг · 15 повт., Факт: 92 кг · 15 повт."]
        let pending = app.buttons["План: — кг · — повт., Факт: не записан"]
        XCTAssertTrue(doneAsPlanned.exists)
        XCTAssertTrue(pending.exists)

        first.tap()
        actualRepetitions.coordinate(withNormalizedOffset: CGVector(dx: 0.995, dy: 0.5)).tap()
        actualRepetitions.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 2) + "11")
        save.tap()
        let corrected = app.buttons["План: 92 кг · 15 повт., Факт: 92 кг · 11 повт."]
        XCTAssertTrue(corrected.waitForExistence(timeout: 5))

        corrected.tap()
        actualWeight.tap()
        actualWeight.typeText("-")
        save.tap()
        XCTAssertTrue(app.staticTexts["Введите неотрицательный вес. Дробную часть можно отделить запятой или точкой."].exists)
        app.buttons["Отмена"].tap()
        XCTAssertTrue(corrected.waitForExistence(timeout: 5))

        completeAsPlanned.tap()
        let doneWithoutNumbers = app.buttons["План: — кг · — повт., Факт: выполнено без чисел"]
        XCTAssertTrue(doneWithoutNumbers.waitForExistence(timeout: 5))
        add.tap()
        actualWeight.tap()
        actualWeight.typeText("0")
        save.tap()
        let zero = app.buttons["План: — кг · — повт., Факт: 0 кг · — повт."]
        XCTAssertTrue(zero.waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        let savedWorkout = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "workout-")).firstMatch
        XCTAssertTrue(savedWorkout.waitForExistence(timeout: 5))
        savedWorkout.tap()
        app.buttons["Жим ногами"].tap()
        XCTAssertTrue(app.staticTexts["Выполнено 4 из 4"].waitForExistence(timeout: 5))
        XCTAssertTrue(corrected.exists)
        XCTAssertTrue(doneAsPlanned.exists)
        XCTAssertTrue(doneWithoutNumbers.exists)
        XCTAssertTrue(zero.exists)
    }
}
