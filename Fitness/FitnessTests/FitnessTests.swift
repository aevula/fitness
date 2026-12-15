import Foundation
import SwiftData
import Testing
@testable import Fitness

@Test @MainActor
func createdWorkoutSurvivesReopeningTheStore() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("workouts.store")
    let schema = Schema([Workout.self])
    let configuration = ModelConfiguration(schema: schema, url: url)
    let moscow = TimeZone(identifier: "Europe/Moscow")!
    let losAngeles = TimeZone(identifier: "America/Los_Angeles")!
    var moscowCalendar = Calendar(identifier: .gregorian)
    moscowCalendar.timeZone = moscow
    var losAngelesCalendar = Calendar(identifier: .gregorian)
    losAngelesCalendar.timeZone = losAngeles
    let day = DateComponents(year: 2026, month: 12, day: 11, hour: 12)
    let moscowNoon = moscowCalendar.date(from: day)!
    let losAngelesNoon = losAngelesCalendar.date(from: day)!
    var createdID: UUID?

    do {
        let container = try ModelContainer(for: schema, configurations: [configuration])
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Workout>()) == 0)

        let workout = try WorkoutStore(context: container.mainContext).create(on: moscowNoon, timeZone: moscow)
        createdID = workout.id
        #expect(workout.title == "Новое занятие")
        #expect(workout.date == WorkoutDay.from(losAngelesNoon, timeZone: losAngeles))
        #expect(WorkoutDay.label(workout.date, locale: Locale(identifier: "en_US")) == "Dec 11, 2026")
        #expect(workout.startedAt == nil)
        #expect(workout.finishedAt == nil)
    }

    let reopened = try ModelContainer(for: schema, configurations: [configuration])
    let saved = try reopened.mainContext.fetch(FetchDescriptor<Workout>())
    #expect(saved.count == 1)
    #expect(saved.first?.id == createdID)
    #expect(saved.first?.title == "Новое занятие")
}

@Test @MainActor
func failedSaveDoesNotLeaveAnUnsavedWorkout() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("workouts.store")
    let schema = Schema([Workout.self])
    let writable = ModelConfiguration(schema: schema, url: url)
    _ = try ModelContainer(for: schema, configurations: [writable])
    let configuration = ModelConfiguration(schema: schema, url: url, allowsSave: false)
    let container = try ModelContainer(for: schema, configurations: [configuration])
    let context = container.mainContext

    #expect(throws: Error.self) {
        try WorkoutStore(context: context).create(on: .now)
    }
    context.processPendingChanges()
    #expect(context.insertedModelsArray.isEmpty)
    #expect(try context.fetch(FetchDescriptor<Workout>()).isEmpty)
}

@Test @MainActor
func catalogExerciseSurvivesReopeningTheStore() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("catalog.store")
    let schema = Schema([Workout.self, CatalogExercise.self, Equipment.self, MuscleGroup.self])
    let configuration = ModelConfiguration(schema: schema, url: url)
    var createdID: UUID?

    do {
        let container = try ModelContainer(for: schema, configurations: [configuration])
        #expect(try container.mainContext.fetch(FetchDescriptor<CatalogExercise>()).isEmpty)

        let exercise = try CatalogExerciseStore(context: container.mainContext).create(title: "  Жим ногами  ")
        createdID = exercise.id
        #expect(exercise.title == "Жим ногами")
        #expect(exercise.equipment == nil)
        #expect(exercise.muscleGroups.isEmpty)
        #expect(exercise.technique == nil)
    }

    let reopened = try ModelContainer(for: schema, configurations: [configuration])
    let saved = try reopened.mainContext.fetch(FetchDescriptor<CatalogExercise>())
    #expect(saved.count == 1)
    #expect(saved.first?.id == createdID)
    #expect(saved.first?.title == "Жим ногами")
}

@Test @MainActor
func addingCatalogKeepsExistingWorkouts() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("fitness.store")
    let previousSchema = Schema([PreExpectedValues.Workout.self])
    let previousConfiguration = ModelConfiguration(schema: previousSchema, url: url)
    let workoutID: UUID

    do {
        let container = try ModelContainer(for: previousSchema, configurations: [previousConfiguration])
        let context = container.mainContext
        let workout = PreExpectedValues.Workout(title: "Новое занятие", date: WorkoutDay.from(.now))
        context.insert(workout)
        try context.save()
        workoutID = workout.id
    }

    let currentSchema = Schema(FitnessApp.modelTypes)
    let currentConfiguration = ModelConfiguration(schema: currentSchema, url: url)
    let reopened = try ModelContainer(for: currentSchema, configurations: [currentConfiguration])
    let workouts = try reopened.mainContext.fetch(FetchDescriptor<Workout>())
    #expect(workouts.count == 1)
    #expect(workouts.first?.id == workoutID)
    #expect(try reopened.mainContext.fetch(FetchDescriptor<CatalogExercise>()).isEmpty)
}
