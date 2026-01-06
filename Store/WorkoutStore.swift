import Foundation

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

    init() {
        self.data = AppData.empty()
        load()
    }

    private var dataURL: URL {
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return folder.appendingPathComponent("workout-data.json")
    }

    func load() {
        isLoading = true
        defer { isLoading = false }

        guard let raw = try? Data(contentsOf: dataURL) else {
            data = AppData.sample()
            return
        }

        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            data = try decoder.decode(AppData.self, from: raw)
        } catch {
            data = AppData.sample()
            lastError = "Failed to load saved data: \(error.localizedDescription)"
        }
    }

    private func save() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let encoded = try encoder.encode(data)
            try encoded.write(to: dataURL, options: [.atomic])
        } catch {
            lastError = "Failed to save data: \(error.localizedDescription)"
        }
    }

    func addProgram(name: String, notes: String) {
        let program = WorkoutProgram(name: name, notes: notes)
        data.programs.insert(program, at: 0)
    }

    func deletePrograms(at offsets: IndexSet) {
        data.programs.remove(atOffsets: offsets)
    }

    func importPrograms(from url: URL) {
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
