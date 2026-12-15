//
//  FitnessApp.swift
//  Fitness
//
//  Created by Евула Анджэй on 11.12.2026.
//

import Foundation
import SwiftUI
import SwiftData

@main
struct FitnessApp: App {
    static let modelTypes: [any PersistentModel.Type] = [
        Workout.self, CatalogExercise.self, Equipment.self, MuscleGroup.self, Exercise.self, ExerciseSet.self
    ]

    private let modelContainer = Result {
        let schema = Schema(Self.modelTypes)
        #if DEBUG
        if let value = ProcessInfo.processInfo.environment["FITNESS_UI_TEST_STORE"],
           let id = UUID(uuidString: value) {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("fitness-\(id.uuidString).store")
            let readOnly = ProcessInfo.processInfo.environment["FITNESS_UI_TEST_READ_ONLY"] == "1"
            let configuration = ModelConfiguration(schema: schema, url: url, allowsSave: !readOnly)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
        #endif
        return try ModelContainer(for: schema)
    }

    var body: some Scene {
        WindowGroup {
            switch modelContainer {
            case .success(let container):
                WorkoutsListView()
                    .modelContainer(container)
                    .preferredColorScheme(.dark)
            case .failure:
                Text("Не удалось открыть данные занятий и каталога.")
                    .foregroundStyle(FitnessColors.textPrimary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(FitnessColors.background.ignoresSafeArea())
                    .preferredColorScheme(.dark)
            }
        }
    }
}
