import Foundation
import SwiftData

@Model
final class ExerciseSet {
    var exercise: Exercise
    var position: Int
    var expectedWeight: Decimal?
    var expectedRepetitions: Int?
    private var actualWeight: Decimal?
    private var actualRepetitions: Int?
    private var hasActualResult: Bool?

    var expected: SetValues {
        get { SetValues(weight: expectedWeight, repetitions: expectedRepetitions) }
        set {
            expectedWeight = newValue.weight
            expectedRepetitions = newValue.repetitions
        }
    }

    var actual: SetValues? {
        get {
            guard hasActualResult == true else { return nil }
            return SetValues(weight: actualWeight, repetitions: actualRepetitions)
        }
        set {
            actualWeight = newValue?.weight
            actualRepetitions = newValue?.repetitions
            hasActualResult = newValue == nil ? nil : true
        }
    }

    init(exercise: Exercise, position: Int, expected: SetValues) {
        self.exercise = exercise
        self.position = position
        self.expectedWeight = expected.weight
        self.expectedRepetitions = expected.repetitions
    }

    static func inExercise(_ exerciseID: UUID) -> Predicate<ExerciseSet> {
        #Predicate { $0.exercise.id == exerciseID }
    }
}
