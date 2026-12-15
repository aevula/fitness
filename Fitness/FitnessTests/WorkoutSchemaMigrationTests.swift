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

    _ = try ExerciseSetStore(context: context).add(ExpectedValues(weight: "92", repetitions: "15"), to: exercise)
    #expect(try context.fetchCount(FetchDescriptor<ExerciseSet>()) == 1)

    context.delete(workout)
    try context.save()
    #expect(try context.fetchCount(FetchDescriptor<Exercise>()) == 0)
    #expect(try context.fetchCount(FetchDescriptor<ExerciseSet>()) == 0)
    #expect(try context.fetchCount(FetchDescriptor<CatalogExercise>()) == 1)
}
