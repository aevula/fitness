import SwiftUI

struct WorkoutExerciseDetailView: View {
    let exercise: Exercise

    var body: some View {
        List {
            NavigationLink {
                CatalogExerciseDetailView(exercise: exercise.catalogExercise)
            } label: {
                Text("Сведения из каталога")
                    .foregroundStyle(FitnessColors.textPrimary)
            }
            .listRowBackground(FitnessColors.surface)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(FitnessColors.background.ignoresSafeArea())
        .navigationTitle(exercise.title)
    }
}
