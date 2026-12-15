import Foundation
import SwiftData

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

    var title: String { catalogExercise.title }

    static func inWorkout(_ workoutID: UUID) -> Predicate<Exercise> {
        #Predicate { $0.workout.id == workoutID }
    }
}
