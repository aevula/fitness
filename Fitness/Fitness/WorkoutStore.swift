import Foundation
import SwiftData

@MainActor
struct WorkoutStore {
    let context: ModelContext

    func create(on date: Date, timeZone: TimeZone = .current) throws -> Workout {
        let workout = Workout(title: "Новое занятие", date: WorkoutDay.from(date, timeZone: timeZone))
        context.insert(workout)

        do {
            try context.save()
            return workout
        } catch {
            context.delete(workout)
            throw error
        }
    }

    func addExercise(_ catalogExercise: CatalogExercise, to workout: Workout) throws {
        var lastExercise = FetchDescriptor<Exercise>(
            predicate: Exercise.inWorkout(workout.id),
            sortBy: [SortDescriptor(\.position, order: .reverse)]
        )
        lastExercise.fetchLimit = 1
        let lastPosition = try context.fetch(lastExercise).first?.position ?? -1
        let exercise = Exercise(workout: workout, catalogExercise: catalogExercise, position: lastPosition + 1)
        context.insert(exercise)

        do {
            try context.save()
        } catch {
            context.delete(exercise)
            throw error
        }
    }
}
