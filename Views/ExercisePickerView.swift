import SwiftUI

struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var customName = ""

    let onSelect: (String) -> Void

    private var filtered: [String] {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return ExerciseCatalog.all
        }
        let lowered = query.lowercased()
        return ExerciseCatalog.all.filter { $0.lowercased().contains(lowered) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Custom") {
                    TextField("New exercise name", text: $customName)
                    Button("Add custom") {
                        let name = customName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return }
                        onSelect(name)
                        dismiss()
                    }
                }

                Section("Catalog") {
                    ForEach(filtered, id: \.self) { exercise in
                        Button {
                            onSelect(exercise)
                            dismiss()
                        } label: {
                            Text(exercise)
                        }
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
            .navigationTitle("Pick Exercise")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    ExercisePickerView { _ in }
}
