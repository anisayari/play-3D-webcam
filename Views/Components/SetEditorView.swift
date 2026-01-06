import SwiftUI

struct SetEditorRow: View {
    @Binding var set: ExerciseSet

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Reps")
                    .font(Theme.fontCaption)
                    .foregroundStyle(Theme.muted)
                TextField("0", value: $set.reps, formatter: Formatters.reps)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Weight")
                    .font(Theme.fontCaption)
                    .foregroundStyle(Theme.muted)
                TextField("0", value: $set.weight, formatter: Formatters.weight)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
            }
        }
    }
}

#Preview {
    SetEditorRow(set: .constant(ExerciseSet(reps: 8, weight: 60)))
        .padding()
}
