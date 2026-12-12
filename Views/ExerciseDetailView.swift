import SwiftUI

struct ExerciseDetailView: View {
    @Binding var exercise: WorkoutExercise
    @State private var isLogging = false

    var body: some View {
        List {
            Section("Exercise") {
                TextField("Name", text: $exercise.name)
                TextField("Notes", text: $exercise.notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }

            Section("Plan sets") {
                if exercise.sets.isEmpty {
                    Text("Add your target sets")
                        .font(Theme.fontSubheadline)
                        .foregroundStyle(Theme.muted)
                }

                ForEach(exercise.sets.indices, id: \.self) { index in
                    SetEditorRow(set: $exercise.sets[index])
                }
                .onDelete { offsets in
                    exercise.sets.remove(atOffsets: offsets)
                }

                Button("Add set") {
                    exercise.sets.append(ExerciseSet(reps: 8, weight: 0))
                }
            }

            Section("Logs") {
                if exercise.logs.isEmpty {
                    Text("No logs yet")
                        .font(Theme.fontSubheadline)
                        .foregroundStyle(Theme.muted)
                }

                let logs = exercise.logsNewestFirst
                ForEach(logs) { log in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Formatters.shortDate.string(from: log.date))
                            .font(Theme.fontSubheadline)
                        Text(Formatters.setSummary(log.sets))
                            .font(Theme.fontCaption)
                            .foregroundStyle(Theme.muted)
                        if !log.notes.isEmpty {
                            Text(log.notes)
                                .font(Theme.fontCaption)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    let ids = Set(offsets.map { logs[$0].id })
                    exercise.logs.removeAll { ids.contains($0.id) }
                }

                Button("Log workout") {
                    isLogging = true
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.bg)
        .navigationTitle(exercise.name)
        .sheet(isPresented: $isLogging) {
            LogExerciseView(exercise: $exercise)
        }
    }
}

#Preview {
    NavigationStack {
        ExerciseDetailView(exercise: .constant(WorkoutProgram.sample().days[0].exercises[0]))
    }
}
