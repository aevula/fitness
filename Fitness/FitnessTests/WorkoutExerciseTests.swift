import Foundation
import SwiftData
import Testing
@testable import Fitness

@Test @MainActor
func createdWorkoutExercisesKeepSeparateCatalogEntriesAfterReopening() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("fitness.store")
    let schema = Schema(FitnessApp.modelTypes)
    let configuration = ModelConfiguration(schema: schema, url: url)
    let workoutID: UUID

    do {
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        let store = WorkoutStore(context: context)
        let workout = try store.create(on: .now)
        workoutID = workout.id
        let curl = try CatalogExerciseStore(context: context).create(title: "Сгибание ног")
        try store.addExercise(curl, to: workout)

        try store.createAndAddExercise(title: "\n  Жим ногами\t", to: workout)
        try store.createAndAddExercise(title: "Жим ногами", to: workout)
    }

    let reopened = try ModelContainer(for: schema, configurations: [configuration])
    let context = reopened.mainContext
    let exercises = try context.fetch(FetchDescriptor<Exercise>(
        predicate: Exercise.inWorkout(workoutID), sortBy: [SortDescriptor(\.position)]
    ))
    #expect(exercises.map(\.position) == [0, 1, 2])
    #expect(exercises.map(\.title) == ["Сгибание ног", "Жим ногами", "Жим ногами"])

    let catalog = try context.fetch(FetchDescriptor<CatalogExercise>())
    #expect(catalog.count == 3)
    let presses = catalog.filter { $0.title == "Жим ногами" }
    #expect(presses.count == 2)
    let pressIDs = Set(presses.map(\.id))
    #expect(pressIDs.count == 2)
    #expect(Set(exercises.dropFirst().map { $0.catalogExercise.id }) == pressIDs)
    for press in presses {
        #expect(press.equipment == nil)
        #expect(press.muscleGroups.isEmpty)
        #expect(press.technique == nil)
    }
}

@Test @MainActor
func creatingWorkoutExerciseRejectsWhitespaceWithoutInsertingEitherRecord() throws {
    let schema = Schema(FitnessApp.modelTypes)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    let container = try ModelContainer(for: schema, configurations: [configuration])
    let context = container.mainContext
    let store = WorkoutStore(context: context)
    let workout = try store.create(on: .now)

    #expect(throws: CatalogExerciseStoreError.emptyTitle) {
        try store.createAndAddExercise(title: " \t\n ", to: workout)
    }
    #expect(context.insertedModelsArray.isEmpty)
    #expect(try context.fetchCount(FetchDescriptor<CatalogExercise>()) == 0)
    #expect(try context.fetchCount(FetchDescriptor<Exercise>()) == 0)
}

@Test @MainActor
func failedCreateAndAddLeavesBothStoresIntactAndCanBeRetried() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("fitness.store")
    let schema = Schema(FitnessApp.modelTypes)
    let writable = ModelConfiguration(schema: schema, url: url)
    do {
        let container = try ModelContainer(for: schema, configurations: [writable])
        let context = container.mainContext
        let store = WorkoutStore(context: context)
        let workout = try store.create(on: .now)
        let curl = try CatalogExerciseStore(context: context).create(title: "Сгибание ног")
        try store.addExercise(curl, to: workout)
    }

    let title = "Жим ногами"
    do {
        let readOnly = ModelConfiguration(schema: schema, url: url, allowsSave: false)
        let container = try ModelContainer(for: schema, configurations: [readOnly])
        let context = container.mainContext
        let workout = try #require(context.fetch(FetchDescriptor<Workout>()).first)

        #expect(throws: Error.self) {
            try WorkoutStore(context: context).createAndAddExercise(title: title, to: workout)
        }
        context.processPendingChanges()
        #expect(context.insertedModelsArray.isEmpty)
        #expect(try context.fetch(FetchDescriptor<CatalogExercise>()).map(\.title) == ["Сгибание ног"])
        #expect(try context.fetch(FetchDescriptor<Exercise>()).map(\.title) == ["Сгибание ног"])
    }

    let reopened = try ModelContainer(for: schema, configurations: [writable])
    let context = reopened.mainContext
    #expect(try context.fetch(FetchDescriptor<CatalogExercise>()).map(\.title) == ["Сгибание ног"])
    #expect(try context.fetch(FetchDescriptor<Exercise>()).map(\.title) == ["Сгибание ног"])

    let workout = try #require(context.fetch(FetchDescriptor<Workout>()).first)
    try WorkoutStore(context: context).createAndAddExercise(title: title, to: workout)
    let exercises = try context.fetch(FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\.position)]))
    #expect(exercises.map(\.title) == ["Сгибание ног", title])
    #expect(exercises.map(\.position) == [0, 1])
    #expect(try context.fetchCount(FetchDescriptor<CatalogExercise>()) == 2)
}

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
    let previousSchema = Schema([PreExpectedValues.Workout.self, CatalogExercise.self, Equipment.self, MuscleGroup.self])
    let previousConfiguration = ModelConfiguration(schema: previousSchema, url: url)
    let workoutID: UUID
    let catalogID: UUID
    do {
        let container = try ModelContainer(for: previousSchema, configurations: [previousConfiguration])
        let context = container.mainContext
        let workout = PreExpectedValues.Workout(title: "Новое занятие", date: WorkoutDay.from(.now))
        context.insert(workout)
        workoutID = workout.id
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
