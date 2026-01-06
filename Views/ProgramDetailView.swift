import SwiftUI

struct ProgramDetailView: View {
    @Binding var program: WorkoutProgram
    @State private var isAddingDay = false

    var body: some View {
        List {
            Section("Program") {
                TextField("Name", text: $program.name)
                TextField("Notes", text: $program.notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }

            Section {
                NavigationLink {
                    ProgramPreviewView(program: program)
                } label: {
                    Text("Preview as image")
                }
            }

            Section("Days") {
                if program.days.isEmpty {
                    Text("Add your first day")
                        .font(Theme.fontSubheadline)
                        .foregroundStyle(Theme.muted)
                }

                ForEach($program.days) { $day in
                    NavigationLink {
                        DayDetailView(day: $day)
                    } label: {
                        HStack {
                            Text(day.name)
                            Spacer()
                            Text("\(day.exercises.count) exercises")
                                .font(Theme.fontCaption)
                                .foregroundStyle(Theme.muted)
                        }
                    }
                }
                .onDelete { offsets in
                    program.days.remove(atOffsets: offsets)
                }

                Button("Add day") {
                    isAddingDay = true
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.bg)
        .navigationTitle(program.name)
        .sheet(isPresented: $isAddingDay) {
            NewDaySheet { name in
                program.days.append(WorkoutDay(name: name))
            }
        }
    }
}

private struct NewDaySheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    let onSave: (String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Day") {
                    TextField("Name", text: $name)
                }
            }
            .navigationTitle("New Day")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(trimmed.isEmpty ? "Day" : trimmed)
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProgramDetailView(program: .constant(WorkoutProgram.sample()))
    }
}
