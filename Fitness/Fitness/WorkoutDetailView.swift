import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    let workout: Workout
    @Environment(\.modelContext) private var modelContext
    @Query private var exercises: [Exercise]
    @State private var showFinishConfirmation = false
    @State private var showSaveError = false

    init(workout: Workout) {
        self.workout = workout
        _exercises = Query(filter: Exercise.inWorkout(workout.id), sort: \Exercise.position)
    }

    var body: some View {
        List {
            Text("Дата занятия: \(WorkoutDay.label(workout.date))")
                .foregroundStyle(FitnessColors.textSecondary)
                .accessibilityIdentifier("workout-day")
                .listRowBackground(FitnessColors.surface)

            if let startedAt = workout.startedAt {
                Text("Начало: \(startedAt.formatted(date: .abbreviated, time: .standard))")
                    .foregroundStyle(FitnessColors.textSecondary)
                    .accessibilityIdentifier("workout-started-at")
                    .listRowBackground(FitnessColors.surface)
            }

            if let finishedAt = workout.finishedAt {
                Text("Завершение: \(finishedAt.formatted(date: .abbreviated, time: .standard))")
                    .foregroundStyle(FitnessColors.textSecondary)
                    .accessibilityIdentifier("workout-finished-at")
                    .listRowBackground(FitnessColors.surface)
            } else if workout.startedAt != nil {
                Button("Завершить занятие") { showFinishConfirmation = true }
                    .foregroundStyle(FitnessColors.actionPrimary)
                    .listRowBackground(FitnessColors.surface)
            } else {
                Button("Начать занятие", action: startWorkout)
                    .foregroundStyle(FitnessColors.actionPrimary)
                    .listRowBackground(FitnessColors.surface)
            }

            if exercises.isEmpty {
                Text("Упражнений пока нет")
                    .foregroundStyle(FitnessColors.textSecondary)
                    .listRowBackground(FitnessColors.surface)
            }

            ForEach(exercises) { exercise in
                NavigationLink {
                    WorkoutExerciseDetailView(exercise: exercise)
                } label: {
                    Text(exercise.title)
                        .foregroundStyle(FitnessColors.textPrimary)
                }
                .listRowBackground(FitnessColors.surface)
            }

            NavigationLink {
                WorkoutExercisePickerView(workout: workout)
            } label: {
                Text("Добавить упражнение")
                    .foregroundStyle(FitnessColors.actionPrimary)
            }
            .listRowBackground(FitnessColors.surface)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(FitnessColors.background.ignoresSafeArea())
        .navigationTitle(workout.title)
        .alert("Завершить занятие?", isPresented: $showFinishConfirmation) {
            Button("Отмена", role: .cancel) {}
            Button("Завершить", action: finishWorkout)
        }
        .alert("Не удалось сохранить время занятия", isPresented: $showSaveError) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text("Попробуйте ещё раз.")
        }
    }

    private func startWorkout() {
        do {
            try WorkoutStore(context: modelContext).start(workout)
        } catch {
            showSaveError = true
        }
    }

    private func finishWorkout() {
        do {
            try WorkoutStore(context: modelContext).finish(workout)
        } catch {
            showSaveError = true
        }
    }
}
