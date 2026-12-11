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
}
