import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    let workout: Workout
    @Query private var exercises: [Exercise]

    init(workout: Workout) {
        self.workout = workout
        _exercises = Query(filter: Exercise.inWorkout(workout.id), sort: \Exercise.position)
    }

    var body: some View {
        List {
            Text(WorkoutDay.label(workout.date))
                .foregroundStyle(FitnessColors.textSecondary)
                .listRowBackground(FitnessColors.surface)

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
    }
}
