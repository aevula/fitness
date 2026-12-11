//
//  FitnessApp.swift
//  Fitness
//
//  Created by Евула Анджэй on 11.12.2026.
//

import SwiftUI
import SwiftData

@main
struct FitnessApp: App {
    private let modelContainer = Result {
        try ModelContainer(for: Workout.self, CatalogExercise.self, Equipment.self, MuscleGroup.self)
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
