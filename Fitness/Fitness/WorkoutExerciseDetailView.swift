import SwiftUI
import SwiftData

struct WorkoutExerciseDetailView: View {
    let exercise: Exercise
    @Query private var sets: [ExerciseSet]
    @State private var isAddingSet = false
    @State private var editingSet: ExerciseSet?

    init(exercise: Exercise) {
        self.exercise = exercise
        _sets = Query(filter: ExerciseSet.inExercise(exercise.id), sort: \ExerciseSet.position)
    }

    var body: some View {
        List {
            NavigationLink {
                CatalogExerciseDetailView(exercise: exercise.catalogExercise)
            } label: {
                Text("Сведения из каталога")
                    .foregroundStyle(FitnessColors.textPrimary)
            }
            .listRowBackground(FitnessColors.surface)

            Section("Подходы") {
                ForEach(sets) { set in
                    Button {
                        editingSet = set
                    } label: {
                        let weight = set.expectedWeight?.weightText ?? "—"
                        let repetitions = set.expectedRepetitions.map { String($0) } ?? "—"
                        Text("\(weight) кг · \(repetitions) повт.")
                            .foregroundStyle(FitnessColors.textPrimary)
                    }
                    .listRowBackground(FitnessColors.surface)
                }

                Button("Добавить подход") {
                    isAddingSet = true
                }
                .foregroundStyle(FitnessColors.actionPrimary)
                .listRowBackground(FitnessColors.surface)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(FitnessColors.background.ignoresSafeArea())
        .navigationTitle(exercise.title)
        .sheet(isPresented: $isAddingSet) {
            ExerciseSetEditor(exercise: exercise, set: nil)
        }
        .sheet(item: $editingSet) { set in
            ExerciseSetEditor(exercise: exercise, set: set)
        }
    }
}

private struct ExerciseSetEditor: View {
    let exercise: Exercise
    let set: ExerciseSet?
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var weight: String
    @State private var repetitions: String
    @State private var errorMessage: String?

    init(exercise: Exercise, set: ExerciseSet?) {
        self.exercise = exercise
        self.set = set
        _weight = State(initialValue: ExpectedValues.weightForEditing(set?.expectedWeight))
        _repetitions = State(initialValue: set?.expectedRepetitions.map { String($0) } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Вес, кг") {
                        TextField("Вес, кг", text: $weight, prompt: Text("—"))
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Повторения") {
                        TextField("Повторения", text: $repetitions, prompt: Text("—"))
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                    }
                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }

                if let set {
                    Section {
                        Button("Удалить подход", role: .destructive) {
                            delete(set)
                        }
                    }
                }
            }
            .navigationTitle(set == nil ? "Новый подход" : "Подход")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить", action: save)
                }
            }
        }
    }

    private func save() {
        do {
            let expected = try ExpectedValues(weight: weight, repetitions: repetitions)
            let store = ExerciseSetStore(context: modelContext)
            if let set {
                try store.update(set, expected: expected)
            } else {
                _ = try store.add(expected, to: exercise)
            }
            dismiss()
        } catch ExpectedValuesError.invalidWeight {
            errorMessage = "Введите неотрицательный вес. Дробную часть можно отделить запятой или точкой."
        } catch ExpectedValuesError.invalidRepetitions {
            errorMessage = "Введите целое неотрицательное число повторений."
        } catch {
            errorMessage = "Не удалось сохранить подход. Попробуйте ещё раз."
        }
    }

    private func delete(_ set: ExerciseSet) {
        do {
            try ExerciseSetStore(context: modelContext).delete(set)
            dismiss()
        } catch {
            errorMessage = "Не удалось удалить подход. Попробуйте ещё раз."
        }
    }
}

private extension Decimal {
    var weightText: String {
        description.replacingOccurrences(of: ".", with: Locale.current.decimalSeparator ?? ".")
    }
}
