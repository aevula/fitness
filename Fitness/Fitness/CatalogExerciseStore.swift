import Foundation
import SwiftData

enum CatalogExerciseStoreError: Error {
    case emptyTitle
}

@MainActor
struct CatalogExerciseStore {
    let context: ModelContext

    func create(title: String) throws -> CatalogExercise {
        let normalizedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedTitle.isEmpty else {
            throw CatalogExerciseStoreError.emptyTitle
        }

        let exercise = CatalogExercise(title: normalizedTitle)
        context.insert(exercise)

        do {
            try context.save()
            return exercise
        } catch {
            context.delete(exercise)
            throw error
        }
    }
}
