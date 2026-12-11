import SwiftUI

struct CatalogExerciseDetailView: View {
    let exercise: CatalogExercise

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            detail("Оборудование", value: exercise.equipment?.title)
            detail("Группы мышц", value: exercise.muscleGroups.isEmpty ? nil : exercise.muscleGroups.map(\.title).joined(separator: ", "))
            detail("Техника выполнения", value: exercise.technique)
            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FitnessColors.background.ignoresSafeArea())
        .navigationTitle(exercise.title)
    }

    private func detail(_ title: String, value: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(FitnessColors.textSecondary)
            Text(value ?? "Не указано")
                .foregroundStyle(FitnessColors.textPrimary)
        }
    }
}
