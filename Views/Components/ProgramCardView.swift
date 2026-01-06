import SwiftUI

struct ProgramCardView: View {
    let program: WorkoutProgram

    var body: some View {
        ProgramPreviewCard(program: program)
            .padding(12)
            .background(Theme.bg)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Theme.line, lineWidth: 1)
            )
    }
}

struct ProgramPreviewCard: View {
    let program: WorkoutProgram

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(program.name)
                .font(Theme.fontTitle)
                .foregroundStyle(Theme.fg)

            if !program.notes.isEmpty {
                Text(program.notes)
                    .font(Theme.fontSubheadline)
                    .foregroundStyle(Theme.muted)
            }

            Divider()
                .overlay(Theme.line)

            ForEach(program.days.prefix(4)) { day in
                VStack(alignment: .leading, spacing: 4) {
                    Text(day.name)
                        .font(Theme.fontHeadline)
                    Text(exerciseSummary(for: day))
                        .font(Theme.fontCaption)
                        .foregroundStyle(Theme.muted)
                }
            }

            if program.days.count > 4 {
                Text("+ \(program.days.count - 4) more days")
                    .font(Theme.fontCaption)
                    .foregroundStyle(Theme.muted)
            }
        }
        .foregroundStyle(Theme.fg)
    }

    private func exerciseSummary(for day: WorkoutDay) -> String {
        let names = day.exercises.map { $0.name }
        if names.isEmpty { return "No exercises" }
        let preview = names.prefix(4).joined(separator: ", ")
        if names.count > 4 {
            return "\(preview) + \(names.count - 4)"
        }
        return preview
    }
}

#Preview {
    ProgramCardView(program: WorkoutProgram.sample())
        .padding()
}
