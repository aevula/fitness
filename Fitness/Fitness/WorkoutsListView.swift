import SwiftUI
import SwiftData

struct WorkoutsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Workout.date, order: .reverse) private var workouts: [Workout]
    @State private var path: [Workout] = []
    @State private var showSaveError = false

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if workouts.isEmpty {
                    EmptyWorkoutsView()
                } else {
                    List(workouts) { workout in
                        NavigationLink(value: workout) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(workout.title)
                                    .foregroundStyle(FitnessColors.textPrimary)
                                Text(WorkoutDay.label(workout.date))
                                    .font(.subheadline)
                                    .foregroundStyle(FitnessColors.textSecondary)
                            }
                        }
                        .accessibilityIdentifier("workout-\(workout.id.uuidString)")
                        .listRowBackground(FitnessColors.surface)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .frame(maxWidth: .infinity)
            .background(FitnessColors.background.ignoresSafeArea())
            .navigationTitle("Занятия")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink("Каталог") {
                        CatalogExercisesView()
                    }
                    .tint(FitnessColors.actionPrimary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: createWorkout) {
                        Image(systemName: "plus")
                    }
                    .tint(FitnessColors.actionPrimary)
                    .accessibilityLabel("Создать занятие")
                }
            }
            .navigationDestination(for: Workout.self) { workout in
                WorkoutDetailView(workout: workout)
            }
            .alert("Не удалось сохранить занятие", isPresented: $showSaveError) {
                Button("Понятно", role: .cancel) {}
            } message: {
                Text("Занятие не создано. Попробуйте ещё раз.")
            }
        }
    }

    private func createWorkout() {
        do {
            let workout = try WorkoutStore(context: modelContext).create(on: .now)
            path.append(workout)
        } catch {
            showSaveError = true
        }
    }
}

#Preview {
    WorkoutsListView()
        .modelContainer(for: [Workout.self, CatalogExercise.self, Equipment.self, MuscleGroup.self], inMemory: true)
        .preferredColorScheme(.dark)
}
