import Foundation
import SwiftData

@MainActor
struct ExerciseSetStore {
    let context: ModelContext

    func add(_ expected: SetValues, actual: SetValues? = nil, to exercise: Exercise) throws -> ExerciseSet {
        var lastSet = FetchDescriptor<ExerciseSet>(
            predicate: ExerciseSet.inExercise(exercise.id),
            sortBy: [SortDescriptor(\.position, order: .reverse)]
        )
        lastSet.fetchLimit = 1
        let lastPosition = try context.fetch(lastSet).first?.position ?? -1
        let set = ExerciseSet(exercise: exercise, position: lastPosition + 1, expected: expected)
        if let actual, actual.hasNumbers {
            set.actual = actual
        }
        context.insert(set)

        do {
            try context.save()
            return set
        } catch {
            context.delete(set)
            throw error
        }
    }

    func update(_ set: ExerciseSet, expected: SetValues, actual: SetValues? = nil) throws {
        let newActual = actual ?? set.actual
        let isCompleted = set.actual != nil || newActual?.hasNumbers == true
        try saveChanges(to: set, expected: expected, actual: isCompleted ? newActual : nil)
    }

    func completeAsPlanned(_ set: ExerciseSet) throws {
        guard set.actual == nil else { return }
        try saveChanges(to: set, expected: set.expected, actual: set.expected)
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

    private func saveChanges(to set: ExerciseSet, expected: SetValues, actual: SetValues?) throws {
        let previousExpected = set.expected
        let previousActual = set.actual
        set.expected = expected
        set.actual = actual

        do {
            try context.save()
        } catch {
            set.expected = previousExpected
            set.actual = previousActual
            throw error
        }
    }
}
