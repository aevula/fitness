import Foundation
import SwiftData

@MainActor
struct ExerciseSetStore {
    let context: ModelContext

    func add(_ expected: ExpectedValues, to exercise: Exercise) throws -> ExerciseSet {
        var lastSet = FetchDescriptor<ExerciseSet>(
            predicate: ExerciseSet.inExercise(exercise.id),
            sortBy: [SortDescriptor(\.position, order: .reverse)]
        )
        lastSet.fetchLimit = 1
        let lastPosition = try context.fetch(lastSet).first?.position ?? -1
        let set = ExerciseSet(exercise: exercise, position: lastPosition + 1, expected: expected)
        context.insert(set)

        do {
            try context.save()
            return set
        } catch {
            context.delete(set)
            throw error
        }
    }

    func update(_ set: ExerciseSet, expected: ExpectedValues) throws {
        let previousWeight = set.expectedWeight
        let previousRepetitions = set.expectedRepetitions
        set.expectedWeight = expected.weight
        set.expectedRepetitions = expected.repetitions

        do {
            try context.save()
        } catch {
            set.expectedWeight = previousWeight
            set.expectedRepetitions = previousRepetitions
            throw error
        }
    }

    func delete(_ set: ExerciseSet) throws {
        context.delete(set)

        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
