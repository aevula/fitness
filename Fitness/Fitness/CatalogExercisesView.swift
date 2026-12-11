import SwiftUI
import SwiftData

struct CatalogExercisesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CatalogExercise.title) private var exercises: [CatalogExercise]
    @State private var newTitle = ""
    @State private var showCreatePrompt = false
    @State private var showSaveError = false

    var body: some View {
        Group {
            if exercises.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "dumbbell")
                        .font(.system(size: 36))
                        .foregroundStyle(FitnessColors.actionPrimary)
                    Text("Пока нет упражнений")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(FitnessColors.textPrimary)
                    Text("Нажмите +, чтобы добавить упражнение по названию.")
                        .foregroundStyle(FitnessColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(exercises) { exercise in
                    NavigationLink {
                        CatalogExerciseDetailView(exercise: exercise)
                    } label: {
                        Text(exercise.title)
                            .foregroundStyle(FitnessColors.textPrimary)
                    }
                    .listRowBackground(FitnessColors.surface)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .background(FitnessColors.background.ignoresSafeArea())
        .navigationTitle("Каталог")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    newTitle = ""
                    showCreatePrompt = true
                } label: {
                    Image(systemName: "plus")
                }
                .tint(FitnessColors.actionPrimary)
                .accessibilityLabel("Создать упражнение")
            }
        }
        .alert("Новое упражнение", isPresented: $showCreatePrompt) {
            TextField("Название упражнения", text: $newTitle)
            Button("Отмена", role: .cancel) {}
            Button("Создать") { createExercise() }
                .disabled(newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } message: {
            Text("Для создания достаточно названия.")
        }
        .alert("Не удалось сохранить упражнение", isPresented: $showSaveError) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text("Упражнение не создано. Попробуйте ещё раз.")
        }
    }

    private func createExercise() {
        do {
            _ = try CatalogExerciseStore(context: modelContext).create(title: newTitle)
        } catch {
            showSaveError = true
        }
    }
}
