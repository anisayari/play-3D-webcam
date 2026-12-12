import Foundation
import SwiftUI

@MainActor
final class WorkoutStore: ObservableObject {
    @Published var data: AppData {
        didSet {
            guard !applyingSnapshot else { return }
            save()
        }
    }
    @Published var lastError: String?

    private var applyingSnapshot = false
    private var file: WorkoutFile

    init(fileURL: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("workout-data.json")) {
        self.file = WorkoutFile(url: fileURL)
        self.data = AppData.empty()
        load()
    }

    func load() {
        applyingSnapshot = true
        defer { applyingSnapshot = false }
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
        let next = try file.importingPrograms(from: raw, into: data)
        applyingSnapshot = true
        defer { applyingSnapshot = false }
        data = next
        lastError = nil
    }
}
