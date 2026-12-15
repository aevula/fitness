import Foundation
import SwiftData
import Testing
@testable import Fitness

enum PreExpectedValues {
    @Model
    final class Workout {
        var id: UUID
        var title: String
        var date: Date
        var startedAt: Date?
        var finishedAt: Date?

        init(id: UUID = UUID(), title: String, date: Date) {
            self.id = id
            self.title = title
            self.date = date
        }
    }

    @Model
    final class Exercise {
        var id: UUID
        var workout: Workout
        var catalogExercise: CatalogExercise
        var position: Int

        init(workout: Workout, catalogExercise: CatalogExercise, position: Int) {
            self.id = UUID()
            self.workout = workout
            self.catalogExercise = catalogExercise
            self.position = position
        }
    }
}

private enum PreActualValues {
    @Model
    final class Workout {
        var id: UUID
        var title: String
        var date: Date
        var startedAt: Date?
        var finishedAt: Date?
        @Relationship(deleteRule: .cascade, inverse: \Exercise.workout)
        var exercises: [Exercise]?

        init(title: String, date: Date) {
            self.id = UUID()
            self.title = title
            self.date = date
        }
    }

    @Model
    final class Exercise {
        var id: UUID
        var workout: Workout
        var catalogExercise: CatalogExercise
        var position: Int
        @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.exercise)
        var sets: [ExerciseSet]?

        init(workout: Workout, catalogExercise: CatalogExercise, position: Int) {
            self.id = UUID()
            self.workout = workout
            self.catalogExercise = catalogExercise
            self.position = position
        }
    }

    @Model
    final class ExerciseSet {
        var exercise: Exercise
        var position: Int
        var expectedWeight: Decimal?
        var expectedRepetitions: Int?

        init(exercise: Exercise, position: Int, expectedWeight: Decimal?, expectedRepetitions: Int?) {
            self.exercise = exercise
            self.position = position
            self.expectedWeight = expectedWeight
            self.expectedRepetitions = expectedRepetitions
        }
    }
}

@Test @MainActor
func existingWorkoutsAndExercisesOpenWithEmptySetsAndCanBeEdited() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("fitness.store")
    let previousSchema = Schema([
        PreExpectedValues.Workout.self, CatalogExercise.self, Equipment.self, MuscleGroup.self, PreExpectedValues.Exercise.self
    ])
    let previousConfiguration = ModelConfiguration(schema: previousSchema, url: url)
    let workoutID: UUID
    let exerciseID: UUID
    let catalogID: UUID
    let date = Date(timeIntervalSince1970: 1_700_000_000)
    do {
        let container = try ModelContainer(for: previousSchema, configurations: [previousConfiguration])
        let context = container.mainContext
        let workout = PreExpectedValues.Workout(title: "День ног", date: date)
        let catalog = CatalogExercise(title: "Жим ногами")
        let exercise = PreExpectedValues.Exercise(workout: workout, catalogExercise: catalog, position: 0)
        workoutID = workout.id
        exerciseID = exercise.id
        catalogID = catalog.id
        context.insert(exercise)
        try context.save()
    }

    let schema = Schema(FitnessApp.modelTypes)
    let configuration = ModelConfiguration(schema: schema, url: url)
    let reopened = try ModelContainer(for: schema, configurations: [configuration])
    let context = reopened.mainContext
    let workout = try #require(context.fetch(FetchDescriptor<Workout>()).first)
    let exercise = try #require(context.fetch(FetchDescriptor(predicate: Exercise.inWorkout(workoutID))).first)
    #expect(workout.id == workoutID)
    #expect(workout.title == "День ног")
    #expect(workout.date == date)
    #expect(exercise.id == exerciseID)
    #expect(exercise.catalogExercise.id == catalogID)
    #expect(exercise.title == "Жим ногами")
    #expect(try context.fetchCount(FetchDescriptor<ExerciseSet>()) == 0)

    _ = try ExerciseSetStore(context: context).add(SetValues(weight: "92", repetitions: "15"), to: exercise)
    #expect(try context.fetchCount(FetchDescriptor<ExerciseSet>()) == 1)

    context.delete(workout)
    try context.save()
    #expect(try context.fetchCount(FetchDescriptor<Exercise>()) == 0)
    #expect(try context.fetchCount(FetchDescriptor<ExerciseSet>()) == 0)
    #expect(try context.fetchCount(FetchDescriptor<CatalogExercise>()) == 1)
}

@Test @MainActor
func existingPlannedSetsKeepValuesAndOrderAndCanBeCompleted() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appendingPathComponent("fitness.store")
    let previousSchema = Schema([
        PreActualValues.Workout.self, CatalogExercise.self, Equipment.self, MuscleGroup.self,
        PreActualValues.Exercise.self, PreActualValues.ExerciseSet.self
    ])
    let previousConfiguration = ModelConfiguration(schema: previousSchema, url: url)
    let exerciseID: UUID
    let weight = Decimal(string: "92.5", locale: Locale(identifier: "en_US_POSIX"))
    do {
        let container = try ModelContainer(for: previousSchema, configurations: [previousConfiguration])
        let context = container.mainContext
        let workout = PreActualValues.Workout(title: "День ног", date: .now)
        let catalog = CatalogExercise(title: "Жим ногами")
        let exercise = PreActualValues.Exercise(workout: workout, catalogExercise: catalog, position: 0)
        exerciseID = exercise.id
        context.insert(PreActualValues.ExerciseSet(exercise: exercise, position: 4, expectedWeight: nil, expectedRepetitions: 0))
        context.insert(PreActualValues.ExerciseSet(exercise: exercise, position: 0, expectedWeight: weight, expectedRepetitions: 15))
        try context.save()
    }

    let schema = Schema(FitnessApp.modelTypes)
    let configuration = ModelConfiguration(schema: schema, url: url)
    let descriptor = FetchDescriptor(predicate: ExerciseSet.inExercise(exerciseID), sortBy: [SortDescriptor(\.position)])
    do {
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = container.mainContext
        let sets = try context.fetch(descriptor)
        #expect(sets.map(\.position) == [0, 4])
        #expect(sets.map(\.expectedWeight) == [weight, nil])
        #expect(sets.map(\.expectedRepetitions) == [15, 0])
        #expect(sets.allSatisfy { $0.actual == nil })

        let first = try #require(sets.first)
        try ExerciseSetStore(context: context).completeAsPlanned(first)
    }

    let reopened = try ModelContainer(for: schema, configurations: [configuration])
    let sets = try reopened.mainContext.fetch(descriptor)
    #expect(sets.map { $0.actual?.weight } == [weight, nil])
    #expect(sets.map { $0.actual?.repetitions } == [15, nil])
    #expect(sets.map { $0.actual != nil } == [true, false])
}
