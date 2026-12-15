import SwiftUI
import SwiftData

struct WorkoutExercisePickerView: View {
    let workout: Workout
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \CatalogExercise.title) private var exercises: [CatalogExercise]
    @State private var exerciseForDetails: CatalogExercise?
    @State private var newTitle = ""
    @State private var showCreatePrompt = false
    @State private var showCreateError = false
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
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if showCreateError {
                Text("Не удалось добавить упражнение. Попробуйте ещё раз.")
                    .foregroundStyle(FitnessColors.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(FitnessColors.surface)
            }
        }
        .background(FitnessColors.background.ignoresSafeArea())
        .navigationTitle("Выбор упражнения")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if !showCreateError {
                        newTitle = ""
                    }
                    showCreateError = false
                    showCreatePrompt = true
                } label: {
                    Image(systemName: "plus")
                }
                .tint(FitnessColors.actionPrimary)
                .accessibilityLabel("Создать упражнение")
            }
        }
        .navigationDestination(item: $exerciseForDetails) { exercise in
            CatalogExerciseDetailView(exercise: exercise)
        }
        .alert("Новое упражнение", isPresented: $showCreatePrompt) {
            TextField("Название упражнения", text: $newTitle)
            Button("Отмена", role: .cancel) {}
            Button("Создать и добавить", action: createAndAdd)
                .disabled(CatalogExerciseStore.normalizedTitle(newTitle) == nil)
        }
        .alert("Не удалось добавить упражнение", isPresented: $showSaveError) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text("Попробуйте ещё раз.")
        }
    }

    private func add(_ exercise: CatalogExercise) {
        showCreateError = false
        do {
            try WorkoutStore(context: modelContext).addExercise(exercise, to: workout)
            dismiss()
        } catch {
            showSaveError = true
        }
    }

    private func createAndAdd() {
        do {
            try WorkoutStore(context: modelContext).createAndAddExercise(title: newTitle, to: workout)
            dismiss()
        } catch {
            showCreateError = true
        }
    }
}
