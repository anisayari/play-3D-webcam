import SwiftUI

struct LogExerciseView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var exercise: WorkoutExercise
    @State private var date: Date
    @State private var sets: [ExerciseSet]
    @State private var notes: String

    init(exercise: Binding<WorkoutExercise>) {
        self._exercise = exercise
        let baseSets = exercise.wrappedValue.sets
        self._sets = State(initialValue: baseSets.isEmpty ? [ExerciseSet(reps: 8, weight: 0)] : baseSets)
        self._date = State(initialValue: Date())
        self._notes = State(initialValue: "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Date") {
                    DatePicker("", selection: $date, displayedComponents: .date)
                        .datePickerStyle(.compact)
                }

                Section("Sets") {
                    ForEach(sets.indices, id: \.self) { index in
                        SetEditorRow(set: $sets[index])
                    }
                    .onDelete { offsets in
                        sets.remove(atOffsets: offsets)
                    }

                    Button("Add set") {
                        sets.append(ExerciseSet(reps: 8, weight: 0))
                    }
                }

                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3, reservesSpace: true)
                }
            }
            .navigationTitle("Log Workout")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let log = ExerciseLog(date: date, sets: sets, notes: notes)
                        exercise.logs.insert(log, at: 0)
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    LogExerciseView(exercise: .constant(WorkoutProgram.sample().days[0].exercises[0]))
}
