import Foundation
import SwiftData

@Model
final class Workout {
    var id: UUID
    var title: String
    var date: Date
    var startedAt: Date?
    var finishedAt: Date?
    @Relationship(deleteRule: .cascade, inverse: \Exercise.workout)
    var exercises: [Exercise]?

    init(id: UUID = UUID(), title: String, date: Date) {
        self.id = id
        self.title = title
        self.date = date
    }
}
