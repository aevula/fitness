import Foundation
import SwiftData
import Testing
@testable import Fitness

@Test @MainActor
func actualValuesAreIndependentOfPlansAndOtherWorkoutsAfterReopening() throws {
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
        let originalPlan = try SetValues(weight: "92", repetitions: "15")
        let empty = try SetValues(weight: "", repetitions: "")
        let manual = try store.add(originalPlan, to: firstExercise)
        let asPlanned = try store.add(SetValues(weight: "", repetitions: "0"), to: firstExercise)
        let pending = try store.add(originalPlan, actual: empty, to: firstExercise)
        let completedEmpty = try store.add(empty, to: firstExercise)
        let withoutPlan = try store.add(empty, actual: SetValues(weight: "0", repetitions: ""), to: firstExercise)
        let other = try store.add(originalPlan, to: secondExercise)

        try store.update(manual, expected: originalPlan, actual: SetValues(weight: "92", repetitions: "12"))
        try store.completeAsPlanned(asPlanned)
        #expect(manual.actual?.weight == 92)
        #expect(manual.actual?.repetitions == 12)
        #expect(manual.expectedRepetitions == 15)
        #expect(asPlanned.actual?.weight == nil)
        #expect(asPlanned.actual?.repetitions == 0)
        #expect(pending.actual == nil)
        #expect(other.actual == nil)

        let editedPlan = try SetValues(weight: "95,25", repetitions: "14")
        try store.update(manual, expected: editedPlan, actual: SetValues(weight: "", repetitions: "11"))
        try store.update(asPlanned, expected: editedPlan)
        try store.completeAsPlanned(asPlanned)
        try store.completeAsPlanned(completedEmpty)
        try store.update(pending, expected: originalPlan, actual: empty)
        try store.update(withoutPlan, expected: empty, actual: empty)
    }

    let reopened = try ModelContainer(for: schema, configurations: [configuration])
    let context = reopened.mainContext
    let firstSets = try context.fetch(FetchDescriptor(
        predicate: ExerciseSet.inExercise(firstExerciseID), sortBy: [SortDescriptor(\.position)]
    ))
    let secondSets = try context.fetch(FetchDescriptor(predicate: ExerciseSet.inExercise(secondExerciseID)))
    #expect(firstSets.map { $0.actual != nil } == [true, true, false, true, true])
    #expect(firstSets.map(\.expectedRepetitions) == [14, 14, 15, nil, nil])
    #expect(firstSets.map { $0.actual?.weight } == [nil, nil, nil, nil, nil])
    #expect(firstSets.map { $0.actual?.repetitions } == [11, 0, nil, nil, nil])
    #expect(secondSets.map(\.expectedRepetitions) == [15])
    #expect(secondSets.map { $0.actual != nil } == [false])
}
