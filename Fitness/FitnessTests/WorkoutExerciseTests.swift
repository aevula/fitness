import Foundation
import SwiftData
import Testing
@testable import Fitness

@Test @MainActor
func workoutExercisesKeepTheirOrderAndSharedCatalogReferenceAfterReopening() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("fitness.store")
    let schema = Schema(FitnessApp.modelTypes)
    let configuration = ModelConfiguration(schema: schema, url: url)
    let workoutIDs: (first: UUID, second: UUID)
    let sharedCatalogID: UUID

    do {
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let workoutStore = WorkoutStore(context: container.mainContext)
        let catalogStore = CatalogExerciseStore(context: container.mainContext)
        let first = try workoutStore.create(on: .now)
        let second = try workoutStore.create(on: .now)
        let press = try catalogStore.create(title: "Жим ногами")
        let curl = try catalogStore.create(title: "Сгибание ног")
        workoutIDs = (first.id, second.id)
        sharedCatalogID = press.id

        try workoutStore.addExercise(curl, to: first)
        try workoutStore.addExercise(press, to: first)
        try workoutStore.addExercise(press, to: second)
        try workoutStore.addExercise(curl, to: first)
    }

    let reopened = try ModelContainer(for: schema, configurations: [configuration])
    let context = reopened.mainContext
    let exercises = try context.fetch(FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\.position)]))
    let first = exercises.filter { $0.workout.id == workoutIDs.first }
    let second = exercises.filter { $0.workout.id == workoutIDs.second }

    #expect(first.map(\.title) == ["Сгибание ног", "Жим ногами", "Сгибание ног"])
    #expect(second.map(\.title) == ["Жим ногами"])
    #expect(Set(exercises.map(\.id)).count == 4)
    #expect(first.map(\.position) == [0, 1, 2])
    #expect(second.map(\.position) == [0])
    let linked = exercises.filter { $0.catalogExercise.id == sharedCatalogID }
    #expect(Set(linked.map { $0.workout.id }) == [workoutIDs.first, workoutIDs.second])

    let catalog = try context.fetch(FetchDescriptor<CatalogExercise>())
    let press = try #require(catalog.first { $0.id == sharedCatalogID })
    press.title = "Жим платформы"
    try context.save()
    #expect(linked.map(\.title) == ["Жим платформы", "Жим платформы"])
}

@Test @MainActor
func failedAddDoesNotLeaveAnUnsavedExercise() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("fitness.store")
    let schema = Schema(FitnessApp.modelTypes)
    let writable = ModelConfiguration(schema: schema, url: url)
    do {
        let container = try ModelContainer(for: schema, configurations: [writable])
        _ = try WorkoutStore(context: container.mainContext).create(on: .now)
        _ = try CatalogExerciseStore(context: container.mainContext).create(title: "Жим ногами")
    }

    let readOnly = ModelConfiguration(schema: schema, url: url, allowsSave: false)
    let container = try ModelContainer(for: schema, configurations: [readOnly])
    let context = container.mainContext
    let workout = try #require(context.fetch(FetchDescriptor<Workout>()).first)
    let press = try #require(context.fetch(FetchDescriptor<CatalogExercise>()).first)

    #expect(throws: Error.self) {
        try WorkoutStore(context: context).addExercise(press, to: workout)
    }
    context.processPendingChanges()
    #expect(context.insertedModelsArray.isEmpty)
    #expect(try context.fetch(FetchDescriptor<Exercise>()).isEmpty)
    #expect(try context.fetchCount(FetchDescriptor<Workout>()) == 1)
    #expect(try context.fetchCount(FetchDescriptor<CatalogExercise>()) == 1)
}

@Test @MainActor
func addingWorkoutExercisesKeepsExistingWorkoutsAndCatalog() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("fitness.store")
    let previousSchema = Schema([Workout.self, CatalogExercise.self, Equipment.self, MuscleGroup.self])
    let previousConfiguration = ModelConfiguration(schema: previousSchema, url: url)
    let workoutID: UUID
    let catalogID: UUID
    do {
        let container = try ModelContainer(for: previousSchema, configurations: [previousConfiguration])
        let context = container.mainContext
        workoutID = try WorkoutStore(context: context).create(on: .now).id
        let exercise = try CatalogExerciseStore(context: context).create(title: "Жим ногами")
        catalogID = exercise.id
        exercise.equipment = Equipment(title: "Тренажёр")
        exercise.muscleGroups = [MuscleGroup(title: "Квадрицепсы")]
        exercise.technique = "Техника жима"
        try context.save()
    }

    let currentSchema = Schema(FitnessApp.modelTypes)
    let currentConfiguration = ModelConfiguration(schema: currentSchema, url: url)
    let reopened = try ModelContainer(for: currentSchema, configurations: [currentConfiguration])
    let context = reopened.mainContext
    let workout = try #require(context.fetch(FetchDescriptor<Workout>()).first)
    let press = try #require(context.fetch(FetchDescriptor<CatalogExercise>()).first)
    #expect(workout.id == workoutID)
    #expect(workout.title == "Новое занятие")
    #expect(press.id == catalogID)
    #expect(press.title == "Жим ногами")
    #expect(press.equipment?.title == "Тренажёр")
    #expect(press.muscleGroups.map(\.title) == ["Квадрицепсы"])
    #expect(press.technique == "Техника жима")
    #expect(try context.fetchCount(FetchDescriptor<Exercise>()) == 0)
}
