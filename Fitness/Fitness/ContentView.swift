import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "dumbbell")
                    .font(.system(size: 36))
                    .foregroundStyle(FitnessColors.actionPrimary)

                Text("Пока нет занятий")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(FitnessColors.textPrimary)

                Text("Здесь появятся ваши записи о тренировках.")
                    .font(.body)
                    .foregroundStyle(FitnessColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(FitnessColors.surface, in: RoundedRectangle(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(FitnessColors.border, lineWidth: 1)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(FitnessColors.background.ignoresSafeArea())
            .navigationTitle("Занятия")
        }
    }
}

#Preview {
    ContentView()
        .preferredColorScheme(.dark)
}
