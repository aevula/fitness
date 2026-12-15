import Foundation
import SwiftData
import Testing
@testable import Fitness

@Test
func expectedValuesAcceptEmptyFieldsZeroAndBothDecimalSeparators() throws {
    let empty = try SetValues(weight: " ", repetitions: "")
    #expect(empty.weight == nil)
    #expect(empty.repetitions == nil)

    let weightOnly = try SetValues(weight: "92,5", repetitions: "")
    #expect(weightOnly.weight == Decimal(string: "92.5", locale: Locale(identifier: "en_US_POSIX")))
    #expect(weightOnly.repetitions == nil)

    let dot = try SetValues(weight: "92.5", repetitions: "15")
    #expect(dot.weight == weightOnly.weight)
    #expect(dot.repetitions == 15)

    let zero = try SetValues(weight: "0", repetitions: "0")
    #expect(zero.weight == 0)
    #expect(zero.repetitions == 0)
}

@Test(arguments: [("ar_EG", "92.5"), ("fa_IR", "92.5"), ("ru_RU", "92,5")])
func savedWeightCanBeSubmittedWithoutChanges(localeIdentifier: String, expectedText: String) throws {
    let original = try SetValues(weight: "92.5", repetitions: "")
    let text = SetValues.weightForEditing(original.weight, locale: Locale(identifier: localeIdentifier))
    #expect(text == expectedText)

    let submitted = try SetValues(weight: text, repetitions: "")
    #expect(submitted.weight == original.weight)
}

@Test(arguments: ["-1", "1,2.3", "1e2", "NaN", "кг"])
func expectedValuesRejectInvalidWeight(_ weight: String) {
    #expect(throws: SetValuesError.invalidWeight) {
        try SetValues(weight: weight, repetitions: "15")
    }
}

@Test(arguments: ["-1", "1.5", "1,5", "1e2", "9999999999999999999999"])
func expectedValuesRejectInvalidRepetitions(_ repetitions: String) {
    #expect(throws: SetValuesError.invalidRepetitions) {
        try SetValues(weight: "92", repetitions: repetitions)
    }
}

@Test @MainActor
func exerciseSetsKeepTheirOrderAndStayWithTheirOwnExerciseAfterReopening() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let schema = Schema(FitnessApp.modelTypes)
    let configuration = ModelConfiguration(schema: schema, url: directory.appendingPathComponent("fitness.store"))
    let firstExerciseID: UUID
    let secondExerciseID: UUID
    do {
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        let workoutStore = WorkoutStore(context: context)
        let catalog = try CatalogExerciseStore(context: context).create(title: "Жим ногами")
        let firstWorkout = try workoutStore.create(on: .now)
        let secondWorkout = try workoutStore.create(on: .now)
        try workoutStore.addExercise(catalog, to: firstWorkout)
        try workoutStore.addExercise(catalog, to: secondWorkout)
        let firstExercise = try #require(context.fetch(FetchDescriptor(predicate: Exercise.inWorkout(firstWorkout.id))).first)
        let secondExercise = try #require(context.fetch(FetchDescriptor(predicate: Exercise.inWorkout(secondWorkout.id))).first)
        firstExerciseID = firstExercise.id
        secondExerciseID = secondExercise.id

        let store = ExerciseSetStore(context: context)
        let first = try store.add(SetValues(weight: "92", repetitions: "15"), to: firstExercise)
        let second = try store.add(SetValues(weight: "92", repetitions: "15"), to: firstExercise)
        _ = try store.add(SetValues(weight: "92", repetitions: "12"), to: firstExercise)
        _ = try store.add(SetValues(weight: "", repetitions: "0"), to: secondExercise)
        try store.update(first, expected: SetValues(weight: "92,5", repetitions: ""))
        try store.delete(second)
        _ = try store.add(SetValues(weight: "0", repetitions: ""), to: firstExercise)
    }

    let reopened = try ModelContainer(for: schema, configurations: [configuration])
    let context = reopened.mainContext
    let firstSets = try context.fetch(FetchDescriptor(
        predicate: ExerciseSet.inExercise(firstExerciseID), sortBy: [SortDescriptor(\.position)]
    ))
    let secondSets = try context.fetch(FetchDescriptor(predicate: ExerciseSet.inExercise(secondExerciseID)))
    #expect(firstSets.map(\.position) == [0, 2, 3])
    #expect(firstSets.map(\.expectedWeight) == [Decimal(string: "92.5", locale: Locale(identifier: "en_US_POSIX")), 92, 0])
    #expect(firstSets.map(\.expectedRepetitions) == [nil, 12, nil])
    #expect(secondSets.map(\.expectedWeight) == [nil])
    #expect(secondSets.map(\.expectedRepetitions) == [0])
}

@Test @MainActor
func deletingAnExerciseOrWorkoutCascadesOnlyToItsSets() throws {
    let schema = Schema(FitnessApp.modelTypes)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    let container = try ModelContainer(for: schema, configurations: [configuration])
    let context = container.mainContext
    let workoutStore = WorkoutStore(context: context)
    let catalog = try CatalogExerciseStore(context: context).create(title: "Жим ногами")
    let firstWorkout = try workoutStore.create(on: .now)
    let secondWorkout = try workoutStore.create(on: .now)
    try workoutStore.addExercise(catalog, to: firstWorkout)
    try workoutStore.addExercise(catalog, to: firstWorkout)
    try workoutStore.addExercise(catalog, to: secondWorkout)
    let firstExercises = try context.fetch(FetchDescriptor(predicate: Exercise.inWorkout(firstWorkout.id)))
    let firstExercise = try #require(firstExercises.first)
    let secondExercise = try #require(context.fetch(FetchDescriptor(predicate: Exercise.inWorkout(secondWorkout.id))).first)

    let store = ExerciseSetStore(context: context)
    for exercise in firstExercises + [secondExercise] {
        _ = try store.add(SetValues(weight: "", repetitions: ""), to: exercise)
    }
    context.delete(firstExercise)
    try context.save()
    #expect(try context.fetchCount(FetchDescriptor<ExerciseSet>()) == 2)

    context.delete(firstWorkout)
    try context.save()
    #expect(try context.fetch(FetchDescriptor<Exercise>()).map(\.id) == [secondExercise.id])
    #expect(try context.fetch(FetchDescriptor<ExerciseSet>()).map { $0.exercise.id } == [secondExercise.id])
    #expect(try context.fetchCount(FetchDescriptor<CatalogExercise>()) == 1)
}

@Test @MainActor
func failedSetWritesKeepTheLastSavedValues() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("fitness.store")
    let schema = Schema(FitnessApp.modelTypes)
    let writable = ModelConfiguration(schema: schema, url: url)
    do {
        let container = try ModelContainer(for: schema, configurations: [writable])
        let context = container.mainContext
        let workoutStore = WorkoutStore(context: context)
        let workout = try workoutStore.create(on: .now)
        try workoutStore.createAndAddExercise(title: "Жим ногами", to: workout)
        let exercise = try #require(context.fetch(FetchDescriptor<Exercise>()).first)
        _ = try ExerciseSetStore(context: context).add(SetValues(weight: "92", repetitions: "15"), to: exercise)
    }

    let readOnly = ModelConfiguration(schema: schema, url: url, allowsSave: false)
    let container = try ModelContainer(for: schema, configurations: [readOnly])
    let context = container.mainContext
    let set = try #require(context.fetch(FetchDescriptor<ExerciseSet>()).first)
    let store = ExerciseSetStore(context: context)
    let newValues = try SetValues(weight: "0", repetitions: "")

    #expect(throws: Error.self) { try store.add(newValues, to: set.exercise) }
    #expect(throws: Error.self) { try store.update(set, expected: newValues, actual: newValues) }
    #expect(set.expectedWeight == 92)
    #expect(set.expectedRepetitions == 15)
    #expect(set.actual == nil)
    #expect(throws: Error.self) { try store.completeAsPlanned(set) }
    #expect(set.actual == nil)
    #expect(throws: Error.self) { try store.delete(set) }
    context.processPendingChanges()

    let sets = try context.fetch(FetchDescriptor<ExerciseSet>())
    #expect(sets.map(\.expectedWeight) == [92])
    #expect(sets.map(\.expectedRepetitions) == [15])
}
