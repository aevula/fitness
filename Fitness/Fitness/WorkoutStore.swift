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

    func start(_ workout: Workout, at time: Date = .now) throws {
        guard workout.startedAt == nil, workout.finishedAt == nil else { return }
        workout.startedAt = time

        do {
            try context.save()
        } catch {
            workout.startedAt = nil
            throw error
        }
    }

    func finish(_ workout: Workout, at time: Date = .now) throws {
        guard workout.startedAt != nil, workout.finishedAt == nil else { return }
        workout.finishedAt = time

        do {
            try context.save()
        } catch {
            workout.finishedAt = nil
            throw error
        }
    }

    func addExercise(_ catalogExercise: CatalogExercise, to workout: Workout) throws {
        let exercise = try makeExercise(catalogExercise, in: workout)
        context.insert(exercise)

        do {
            try context.save()
        } catch {
            context.delete(exercise)
            throw error
        }
    }

    func createAndAddExercise(title: String, to workout: Workout) throws {
        let catalogExercise = try CatalogExerciseStore.makeExercise(title: title)
        let exercise = try makeExercise(catalogExercise, in: workout)
        context.insert(catalogExercise)
        context.insert(exercise)

        do {
            try context.save()
        } catch {
            context.delete(exercise)
            context.delete(catalogExercise)
            throw error
        }
    }

    private func makeExercise(_ catalogExercise: CatalogExercise, in workout: Workout) throws -> Exercise {
        var lastExercise = FetchDescriptor<Exercise>(
            predicate: Exercise.inWorkout(workout.id),
            sortBy: [SortDescriptor(\.position, order: .reverse)]
        )
        lastExercise.fetchLimit = 1
        let lastPosition = try context.fetch(lastExercise).first?.position ?? -1
        return Exercise(workout: workout, catalogExercise: catalogExercise, position: lastPosition + 1)
    }
}
