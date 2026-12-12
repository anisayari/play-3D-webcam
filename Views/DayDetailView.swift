import SwiftUI

struct DayDetailView: View {
    @Binding var day: WorkoutDay
    @State private var newExerciseName = ""
    @State private var showCatalog = false
    @State private var catalogQuery = ""
    @State private var showResetAlert = false

    private var filteredCatalog: [String] {
        let trimmed = catalogQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return Array(ExerciseCatalog.all.prefix(20))
        }
        let lowered = trimmed.lowercased()
        return ExerciseCatalog.all.filter { $0.lowercased().contains(lowered) }.prefix(20).map { $0 }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                dayHeader

                if day.exercises.isEmpty {
                    Text("Add exercises to start your session")
                        .font(Theme.fontSubheadline)
                        .foregroundStyle(Theme.muted)
                }

                ForEach($day.exercises) { $exercise in
                    let id = exercise.id
                    ExerciseSessionCard(exercise: $exercise) {
                        if let index = day.exercises.firstIndex(where: { $0.id == id }) {
                            day.exercises.remove(at: index)
                        }
                    }
                }

                addExerciseSection
            }
            .padding()
        }
        .background(Theme.bg)
        .navigationTitle(day.name)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Reset") {
                    showResetAlert = true
                }
                .disabled(!day.exercises.contains { $0.sets.contains(where: \.isCompleted) })
            }
        }
        .alert("Reset session?", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                day = day.resettingCheckmarks()
            }
        } message: {
            Text("This clears all checkmarks for today.")
        }
    }

    private var dayHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Day")
                .font(Theme.fontCaption)
                .foregroundStyle(Theme.muted)
            TextField("Name", text: $day.name)
                .textFieldStyle(.roundedBorder)
        }
        .padding(12)
        .background(Theme.bg)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private var addExerciseSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Add exercise")
                .font(Theme.fontCaption)
                .foregroundStyle(Theme.muted)

            HStack(spacing: 8) {
                TextField("Exercise name", text: $newExerciseName)
                    .textFieldStyle(.roundedBorder)
                Button("Add") {
                    addExercise(name: newExerciseName)
                }
                .buttonStyle(.bordered)
                .tint(Theme.fg)
            }

            Button(showCatalog ? "Hide catalog" : "Show catalog") {
                showCatalog.toggle()
            }
            .buttonStyle(.bordered)
            .tint(Theme.fg)

            if showCatalog {
                TextField("Search catalog", text: $catalogQuery)
                    .textFieldStyle(.roundedBorder)

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(filteredCatalog, id: \.self) { exercise in
                        Button {
                            addExercise(name: exercise)
                        } label: {
                            HStack(spacing: 8) {
                                ExerciseIconView(name: exercise, size: 20)
                                Text(exercise)
                                    .font(Theme.fontSubheadline)
                                Spacer()
                            }
                            .padding(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Theme.line, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(12)
        .background(Theme.bg)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private func addExercise(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        day.exercises.append(WorkoutExercise(name: trimmed))
        newExerciseName = ""
    }
}

private struct ExerciseSessionCard: View {
    @Binding var exercise: WorkoutExercise
    let onDelete: () -> Void
    @State private var isExpanded = true
    @State private var confirmingDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ExerciseIconView(name: exercise.name, size: 28)
                TextField("Exercise", text: $exercise.name)
                    .font(Theme.fontHeadline)
                Spacer()
                Button {
                    isExpanded.toggle()
                } label: {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                }
                .accessibilityLabel(isExpanded ? "Hide sets" : "Show sets")
                Button(role: .destructive) {
                    if exercise.logs.isEmpty {
                        onDelete()
                    } else {
                        confirmingDelete = true
                    }
                } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Delete exercise")
                .confirmationDialog("Delete this exercise and its history?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                    Button("Delete exercise and history", role: .destructive, action: onDelete)
                    Button("Cancel", role: .cancel) {}
                }
            }

            if !exercise.notes.isEmpty {
                Text(exercise.notes)
                    .font(Theme.fontCaption)
                    .foregroundStyle(Theme.muted)
            }

            NavigationLink {
                ExerciseDetailView(exercise: $exercise)
            } label: {
                Label("History and log workout", systemImage: "clock.arrow.circlepath")
                    .font(Theme.fontSubheadline)
            }
            if let latest = exercise.lastLog {
                Text("Last workout · \(Formatters.shortDate.string(from: latest.date))")
                    .font(Theme.fontCaption)
                    .foregroundStyle(Theme.muted)
            }

            if isExpanded {
                if exercise.sets.isEmpty {
                    Text("Add sets")
                        .font(Theme.fontSubheadline)
                        .foregroundStyle(Theme.muted)
                }

                ForEach(exercise.sets.indices, id: \.self) { index in
                    SessionSetRow(
                        index: index + 1,
                        set: $exercise.sets[index]
                    ) {
                        exercise.sets.remove(at: index)
                    }
                }

                Button("Add set") {
                    exercise.sets.append(ExerciseSet(reps: 8, weight: 0))
                }
                .buttonStyle(.bordered)
                .tint(Theme.fg)
            }
        }
        .padding(12)
        .background(Theme.bg)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.line, lineWidth: 1)
        )
    }
}

private struct SessionSetRow: View {
    let index: Int
    @Binding var set: ExerciseSet
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button {
                    set.isCompleted.toggle()
                } label: {
                    Label("Set \(index)", systemImage: set.isCompleted ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(Theme.fg)
                }
                .accessibilityValue(set.isCompleted ? "Completed" : "Not completed")
                Spacer()
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "xmark")
                }
                .accessibilityLabel("Delete set \(index)")
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { fields }
                VStack(alignment: .leading, spacing: 8) { fields }
            }
        }
        .padding(8)
        .background(set.isCompleted ? Theme.line.opacity(0.06) : Theme.bg)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    @ViewBuilder private var fields: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Reps")
                .font(Theme.fontCaption)
                .foregroundStyle(Theme.muted)
            StepperFieldInt(value: $set.reps, step: 1)
        }
        VStack(alignment: .leading, spacing: 4) {
            Text("Weight")
                .font(Theme.fontCaption)
                .foregroundStyle(Theme.muted)
            StepperFieldDouble(value: $set.weight, step: 2.5)
        }
    }
}

private struct StepperFieldInt: View {
    @Binding var value: Int
    let step: Int

    var body: some View {
        HStack(spacing: 6) {
            StepperButton(label: "minus", action: {
                value = value > step ? value - step : 0
            })
            .accessibilityLabel("Decrease reps")

            TextField("0", value: $value, formatter: Formatters.reps)
                .accessibilityLabel("Reps")
                .textFieldStyle(.roundedBorder)
                .keyboardType(.numberPad)
                .frame(width: 48)

            StepperButton(label: "plus", action: {
                if value <= Int.max - step { value += step }
            })
            .disabled(value > Int.max - step)
            .accessibilityLabel("Increase reps")
        }
    }
}

private struct StepperFieldDouble: View {
    @Binding var value: Double
    let step: Double

    var body: some View {
        HStack(spacing: 6) {
            StepperButton(label: "minus", action: {
                value = max(0, value - step)
            })
            .accessibilityLabel("Decrease weight")

            TextField("0", value: $value, formatter: Formatters.weight)
                .accessibilityLabel("Weight")
                .textFieldStyle(.roundedBorder)
                .keyboardType(.decimalPad)
                .frame(width: 64)

            StepperButton(label: "plus", action: {
                value += step
            })
            .accessibilityLabel("Increase weight")
        }
    }
}

private struct StepperButton: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: label)
                .font(Theme.fontCaption)
                .foregroundStyle(Theme.fg)
                .frame(width: 22, height: 22)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Theme.line, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        DayDetailView(day: .constant(WorkoutProgram.sample().days[0]))
    }
}
