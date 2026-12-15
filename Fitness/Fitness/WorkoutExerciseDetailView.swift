import SwiftUI
import SwiftData

struct WorkoutExerciseDetailView: View {
    let exercise: Exercise
    @Environment(\.modelContext) private var modelContext
    @Query private var sets: [ExerciseSet]
    @State private var isAddingSet = false
    @State private var editingSet: ExerciseSet?
    @State private var cannotCompleteSet = false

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
                Text("Выполнено \(sets.count { $0.actual != nil }) из \(sets.count)")
                    .listRowBackground(FitnessColors.surface)

                ForEach(sets) { set in
                    let actual = set.actual
                    let planText = "План: \(valuesText(weight: set.expectedWeight, repetitions: set.expectedRepetitions))"
                    let factText = actualText(actual)
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            editingSet = set
                        } label: {
                            VStack(alignment: .leading) {
                                Text(planText)
                                Text(factText)
                            }
                            .foregroundStyle(FitnessColors.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("\(planText), \(factText)")

                        if actual == nil {
                            Button("Выполнено по плану") {
                                completeAsPlanned(set)
                            }
                            .buttonStyle(.borderless)
                            .foregroundStyle(FitnessColors.actionPrimary)
                        }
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
        .alert("Не удалось отметить подход выполненным", isPresented: $cannotCompleteSet) {
            Button("ОК", role: .cancel) {}
        } message: {
            Text("Попробуйте ещё раз.")
        }
    }

    private func completeAsPlanned(_ set: ExerciseSet) {
        do {
            try ExerciseSetStore(context: modelContext).completeAsPlanned(set)
        } catch {
            cannotCompleteSet = true
        }
    }

    private func actualText(_ actual: SetValues?) -> String {
        guard let actual else { return "Факт: не записан" }
        guard actual.hasNumbers else { return "Факт: выполнено без чисел" }
        return "Факт: \(valuesText(weight: actual.weight, repetitions: actual.repetitions))"
    }

    private func valuesText(weight: Decimal?, repetitions: Int?) -> String {
        let weight = weight?.description.replacingOccurrences(of: ".", with: Locale.current.decimalSeparator ?? ".") ?? "—"
        let repetitions = repetitions.map { String($0) } ?? "—"
        return "\(weight) кг · \(repetitions) повт."
    }
}

private struct ExerciseSetEditor: View {
    let exercise: Exercise
    let set: ExerciseSet?
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var expectedWeight: String
    @State private var expectedRepetitions: String
    @State private var actualWeight: String
    @State private var actualRepetitions: String
    @State private var errorMessage: String?

    init(exercise: Exercise, set: ExerciseSet?) {
        self.exercise = exercise
        self.set = set
        _expectedWeight = State(initialValue: SetValues.weightForEditing(set?.expectedWeight))
        _expectedRepetitions = State(initialValue: set?.expectedRepetitions.map { String($0) } ?? "")
        _actualWeight = State(initialValue: SetValues.weightForEditing(set?.actual?.weight))
        _actualRepetitions = State(initialValue: set?.actual?.repetitions.map { String($0) } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("План") {
                    LabeledContent("Вес, кг") {
                        TextField("Плановый вес, кг", text: $expectedWeight, prompt: Text("—"))
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("expectedWeight")
                    }
                    LabeledContent("Повторения") {
                        TextField("Плановые повторения", text: $expectedRepetitions, prompt: Text("—"))
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("expectedRepetitions")
                    }
                }

                Section("Факт") {
                    LabeledContent("Вес, кг") {
                        TextField("Фактический вес, кг", text: $actualWeight, prompt: Text("—"))
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("actualWeight")
                    }
                    LabeledContent("Повторения") {
                        TextField("Фактические повторения", text: $actualRepetitions, prompt: Text("—"))
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("actualRepetitions")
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
            .safeAreaInset(edge: .bottom) {
                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(FitnessColors.surface)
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
            let expected = try SetValues(weight: expectedWeight, repetitions: expectedRepetitions)
            let actual = try SetValues(weight: actualWeight, repetitions: actualRepetitions)
            let store = ExerciseSetStore(context: modelContext)
            if let set {
                try store.update(set, expected: expected, actual: actual)
            } else {
                _ = try store.add(expected, actual: actual, to: exercise)
            }
            dismiss()
        } catch SetValuesError.invalidWeight {
            errorMessage = "Введите неотрицательный вес. Дробную часть можно отделить запятой или точкой."
        } catch SetValuesError.invalidRepetitions {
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
