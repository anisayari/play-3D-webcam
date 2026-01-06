import SwiftUI

struct ExerciseCatalogView: View {
    @State private var query = ""

    private var filtered: [String] {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return ExerciseCatalog.all
        }
        let lowered = query.lowercased()
        return ExerciseCatalog.all.filter { $0.lowercased().contains(lowered) }
    }

    var body: some View {
        List {
            Section("Library") {
                Text("\(filtered.count) exercises")
                    .font(Theme.fontCaption)
                    .foregroundStyle(Theme.muted)

                ForEach(filtered, id: \.self) { exercise in
                    HStack(spacing: 8) {
                        ExerciseIconView(name: exercise, size: 20)
                        Text(exercise)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.bg)
        .navigationTitle("Exercises")
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
    }
}

#Preview {
    NavigationStack {
        ExerciseCatalogView()
    }
}
