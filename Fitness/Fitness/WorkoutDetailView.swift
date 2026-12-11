import SwiftUI

struct WorkoutDetailView: View {
    let workout: Workout

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(WorkoutDay.label(workout.date))
                .foregroundStyle(FitnessColors.textSecondary)

            Text("Упражнений пока нет")
                .foregroundStyle(FitnessColors.textSecondary)

            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FitnessColors.background.ignoresSafeArea())
        .navigationTitle(workout.title)
    }
}
