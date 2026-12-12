import SwiftUI
import UniformTypeIdentifiers

struct ProgramListView: View {
    @EnvironmentObject private var store: WorkoutStore
    @State private var isImporting = false
    @State private var isShowingPaste = false
    @State private var isShowingNewProgram = false

    var body: some View {
        List {
            if store.data.programs.isEmpty {
                VStack(spacing: 8) {
                    Text("No programs yet")
                        .font(Theme.fontHeadline)
                    Text("Create one or import JSON")
                        .font(Theme.fontSubheadline)
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .listRowSeparator(.hidden)
            }

            ForEach($store.data.programs) { $program in
                NavigationLink {
                    ProgramDetailView(program: $program)
                } label: {
                    ProgramCardView(program: program)
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Theme.bg)
            }
            .onDelete(perform: store.deletePrograms)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.bg)
        .navigationTitle("Programs")
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarLeading) {
                Button("Import JSON") {
                    isImporting = true
                }
                Button("Paste JSON") {
                    isShowingPaste = true
                }
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                Button("New") {
                    isShowingNewProgram = true
                }
            }
        }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    store.importPrograms(from: url)
                }
            case .failure(let error):
                store.lastError = "Import failed: \(error.localizedDescription)"
            }
        }
        .sheet(isPresented: $isShowingNewProgram) {
            NewProgramSheet { name, notes in
                store.addProgram(name: name, notes: notes)
            }
        }
        .sheet(isPresented: $isShowingPaste) {
            PasteJSONSheet { json in
                try store.importPrograms(from: Data(json.utf8))
            }
        }
        .alert("Error", isPresented: Binding(
            get: { store.lastError != nil },
            set: { newValue in
                if !newValue { store.lastError = nil }
            }
        )) {
            Button("OK", role: .cancel) {
                store.lastError = nil
            }
        } message: {
            Text(store.lastError ?? "")
        }
    }
}

private struct NewProgramSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var notes = ""

    let onSave: (String, String) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Program") {
                    TextField("Name", text: $name)
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3, reservesSpace: true)
                }
            }
            .navigationTitle("New Program")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(trimmed.isEmpty ? "Program" : trimmed, notes)
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct PasteJSONSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var jsonText = ""
    @State private var importError: String?
    let onImport: (String) throws -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Paste your JSON program")
                    .font(Theme.fontHeadline)
                TextEditor(text: $jsonText)
                    .font(.system(.body, design: .monospaced))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Theme.line, lineWidth: 1)
                    )
            }
            .padding()
            .navigationTitle("Paste JSON")
            .alert("Import failed", isPresented: Binding(
                get: { importError != nil },
                set: { if !$0 { importError = nil } }
            )) {
                Button("Edit JSON", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        do {
                            try onImport(jsonText)
                            dismiss()
                        } catch {
                            importError = error.localizedDescription
                        }
                    }
                    .disabled(jsonText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ProgramListView()
    }
    .environmentObject(WorkoutStore())
}
