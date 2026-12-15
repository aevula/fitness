import Foundation
import SwiftData

enum CatalogExerciseStoreError: Error {
    case emptyTitle
}

@MainActor
struct CatalogExerciseStore {
    let context: ModelContext

    func create(title: String) throws -> CatalogExercise {
        let exercise = try Self.makeExercise(title: title)
        context.insert(exercise)

        do {
            try context.save()
            return exercise
        } catch {
            context.delete(exercise)
            throw error
        }
    }

    static func normalizedTitle(_ title: String) -> String? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func makeExercise(title: String) throws -> CatalogExercise {
        guard let title = normalizedTitle(title) else {
            throw CatalogExerciseStoreError.emptyTitle
        }
        return CatalogExercise(title: title)
    }
}
