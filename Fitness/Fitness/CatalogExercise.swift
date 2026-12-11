import Foundation
import SwiftData

@Model
final class CatalogExercise {
    var id: UUID
    var title: String
    var equipment: Equipment?
    var muscleGroups: [MuscleGroup]
    var technique: String?

    init(id: UUID = UUID(), title: String) {
        self.id = id
        self.title = title
        self.equipment = nil
        self.muscleGroups = []
        self.technique = nil
    }
}

@Model
final class Equipment {
    var id: UUID
    var title: String

    init(id: UUID = UUID(), title: String) {
        self.id = id
        self.title = title
    }
}

@Model
final class MuscleGroup {
    var id: UUID
    var title: String

    init(id: UUID = UUID(), title: String) {
        self.id = id
        self.title = title
    }
}
