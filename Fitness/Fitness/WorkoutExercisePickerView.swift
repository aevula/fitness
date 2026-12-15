import SwiftUI
import SwiftData

struct WorkoutExercisePickerView: View {
    let workout: Workout
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \CatalogExercise.title) private var exercises: [CatalogExercise]
    @State private var exerciseForDetails: CatalogExercise?
    @State private var showSaveError = false

    var body: some View {
        Group {
            if exercises.isEmpty {
                ContentUnavailableView("В каталоге пока нет упражнений", systemImage: "dumbbell")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(exercises) { exercise in
                    HStack {
                        Button {
                            add(exercise)
                        } label: {
                            Text(exercise.title)
                                .foregroundStyle(FitnessColors.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }

                        Button {
                            exerciseForDetails = exercise
                        } label: {
                            Image(systemName: "info.circle")
                        }
                        .tint(FitnessColors.actionPrimary)
                        .accessibilityLabel("Сведения об упражнении \(exercise.title)")
                    }
                    .buttonStyle(.borderless)
                    .listRowBackground(FitnessColors.surface)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(FitnessColors.background.ignoresSafeArea())
        .navigationTitle("Выбор упражнения")
        .navigationDestination(item: $exerciseForDetails) { exercise in
            CatalogExerciseDetailView(exercise: exercise)
        }
        .alert("Не удалось добавить упражнение", isPresented: $showSaveError) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text("Попробуйте ещё раз.")
        }
    }

    private func add(_ exercise: CatalogExercise) {
        do {
            try WorkoutStore(context: modelContext).addExercise(exercise, to: workout)
            dismiss()
        } catch {
            showSaveError = true
        }
    }
}
