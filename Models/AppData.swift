import Foundation

struct AppData: Codable {
    var programs: [WorkoutProgram]
    var selectedProgramId: UUID?

    static func empty() -> AppData {
        AppData(programs: [], selectedProgramId: nil)
    }

    static func sample() -> AppData {
        AppData(
            programs: [WorkoutProgram.sample()],
            selectedProgramId: nil
        )
    }
}

/// Keeps the original file available for recovery if decoding a save fails.
struct WorkoutFile {
    let url: URL
    private var needsRecoveryCopy = false

    init(url: URL) {
        self.url = url
    }

    mutating func load() throws -> AppData {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            let data = try decoder.decode(AppData.self, from: Data(contentsOf: url))
            needsRecoveryCopy = false
            return data
        } catch CocoaError.fileReadNoSuchFile {
            needsRecoveryCopy = false
            return AppData.sample()
        } catch let error as NSError where error.domain == NSPOSIXErrorDomain && error.code == ENOENT {
            needsRecoveryCopy = false
            return AppData.sample()
        } catch {
            needsRecoveryCopy = true
            throw error
        }
    }

    mutating func save(_ data: AppData) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let encoded = try encoder.encode(data)
        if needsRecoveryCopy {
            let backup = url.deletingLastPathComponent()
                .appendingPathComponent("workout-recovery-\(UUID().uuidString).json")
            try FileManager.default.copyItem(at: url, to: backup)
            needsRecoveryCopy = false
        }
        try encoded.write(to: url, options: [.atomic])
    }
}
