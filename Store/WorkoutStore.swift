import Foundation
import SwiftUI

@MainActor
final class WorkoutStore: ObservableObject {
    @Published var data: AppData {
        didSet {
            guard !isLoading else { return }
            save()
        }
    }
    @Published var lastError: String?

    private var isLoading = false
    private var file: WorkoutFile

    init() {
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.file = WorkoutFile(url: folder.appendingPathComponent("workout-data.json"))
        self.data = AppData.empty()
        load()
    }

    func load() {
        isLoading = true
        defer { isLoading = false }
        do {
            data = try file.load()
        } catch {
            data = AppData.empty()
            lastError = "Failed to load saved data: \(error.localizedDescription)"
        }
    }

    private func save() {
        do {
            try file.save(data)
        } catch {
            lastError = "Failed to save data: \(error.localizedDescription)"
        }
    }

    func addProgram(name: String, notes: String) {
        let program = WorkoutProgram(name: name, notes: notes)
        data.programs.insert(program, at: 0)
    }

    func deletePrograms(at offsets: IndexSet) {
        var updated = data
        updated.programs.remove(atOffsets: offsets)
        if let selected = updated.selectedProgramId, !updated.programs.contains(where: { $0.id == selected }) {
            updated.selectedProgramId = nil
        }
        data = updated
    }

    func importPrograms(from url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let raw = try Data(contentsOf: url)
            try importPrograms(from: raw)
        } catch {
            lastError = "Import failed: \(error.localizedDescription)"
        }
    }

    func importPrograms(from raw: Data) throws {
        let templates = try ProgramImport.decodeTemplates(from: raw)
        guard !templates.isEmpty else {
            lastError = "No programs found in JSON"
            return
        }
        let newPrograms = templates.map { $0.toProgram() }
        data.programs.insert(contentsOf: newPrograms, at: 0)
    }

    func importPrograms(from jsonText: String) {
        guard let data = jsonText.data(using: .utf8) else {
            lastError = "JSON text is not valid UTF-8"
            return
        }
        do {
            try importPrograms(from: data)
        } catch {
            lastError = "Import failed: \(error.localizedDescription)"
        }
    }
}
