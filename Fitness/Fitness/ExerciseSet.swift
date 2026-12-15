import Foundation
import SwiftData

@Model
final class ExerciseSet {
    var exercise: Exercise
    var position: Int
    var expectedWeight: Decimal?
    var expectedRepetitions: Int?

    init(exercise: Exercise, position: Int, expected: ExpectedValues) {
        self.exercise = exercise
        self.position = position
        self.expectedWeight = expected.weight
        self.expectedRepetitions = expected.repetitions
    }

    static func inExercise(_ exerciseID: UUID) -> Predicate<ExerciseSet> {
        #Predicate { $0.exercise.id == exerciseID }
    }
}
