import Foundation

@main
struct ProgramImportChecks {
    static func decode(_ text: String) throws -> [ProgramTemplate] {
        try ProgramImport.decodeTemplates(from: Data(text.utf8))
    }

    static func invalid(_ text: String) {
        do {
            _ = try decode(text)
            fatalError("Expected import to reject invalid data")
        } catch {
            // Expected failure.
        }
    }

    static func main() throws {
        let sample = try Data(contentsOf: URL(fileURLWithPath: "Resources/program.sample.json"))
        let templates = try ProgramImport.decodeTemplates(from: sample)
        precondition(templates.count == 1)
        precondition(templates[0].days[0].exercises[0].sets?.first?.reps == 8)

        let simple = #"{"name":"Beginner","days":[]}"#
        let detailed = #"""
        {
          "program_name": "Split",
          "schedule": {"Friday": "B", "Monday": "A"},
          "sessions": {
            "A": [{"exercise": "Squat", "sets": " 3 ", "reps": 8, "load": 45}],
            "B": [{"exercise": "Row", "sets": 2, "reps": "10-12"}]
          }
        }
        """#
        let mixed = try decode("{\"programs\":[\(simple),\(detailed)]}")
        precondition(mixed.map(\.name) == ["Beginner", "Split"])
        let days = mixed[1].days
        precondition(days.map(\.name) == ["Monday - A", "Friday - B"])
        precondition(days[0].exercises[0].sets?.map(\.reps) == [8, 8, 8])
        precondition(days[1].exercises[0].sets?.map(\.reps) == [10, 10])
        let repeated = try decode("[\(simple),\(simple)]").map { $0.toProgram() }
        precondition(repeated[0].id != repeated[1].id)

        invalid("{}")
        invalid(#"{"name":"   "}"#)
        invalid(#"{"name":"A","days":"wrong type"}"#)
        invalid(#"{"programs":[{"name":"A"},{}]}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","sets":"3-4"}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","sets":-1}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","reps":-12}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","reps":" -6"}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","sets":10000},{"exercise":"Row"}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","sets":999999999}]}}"#)
        invalid(#"{"program_name":"A","schedule":{"Monday":"B","Friday":"B"},"sessions":{"B":[{"exercise":"Row","sets":5001}]}}"#)
        invalid(#"{"name":"A","days":[{"name":"Day","exercises":[{"name":"Row","sets":[{"weight":-5}]}]}]}"#)
        invalid(#"{"name":"A","days":[{"name":"Day","exercises":[{"name":"Row","sets":[{"reps":"bad"}]}]}]}"#)

        let earlier = ExerciseLog(date: Date(timeIntervalSince1970: 100))
        let later = ExerciseLog(date: Date(timeIntervalSince1970: 200))
        var exercise = WorkoutExercise(name: "Bench press")
        precondition(exercise.lastLog == nil)
        exercise.logs = [later, earlier]
        precondition(exercise.lastLog?.id == later.id)

        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        let saved = AppData(programs: repeated, selectedProgramId: repeated[1].id)
        let roundTrip = try decoder.decode(AppData.self, from: encoder.encode(saved))
        precondition(roundTrip.programs == saved.programs)
        precondition(roundTrip.selectedProgramId == saved.selectedProgramId)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("workout-data.json")
        var file = WorkoutFile(url: url)
        let initial = try file.load()
        precondition(initial.programs.count == 1)
        let damaged = Data(#"{"programs":[{"days":"malformed"}]}"#.utf8)
        try damaged.write(to: url)
        do {
            _ = try file.load()
            fatalError("Expected malformed nested data to be rejected")
        } catch is DecodingError {
            // Expected failure.
        }
        try file.save(saved)
        try file.save(saved)
        let recovered = try file.load()
        precondition(recovered.selectedProgramId == saved.selectedProgramId)
        precondition(recovered.programs.map(\.id) == repeated.map(\.id))
        let backups = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("workout-recovery-") }
        precondition(backups.count == 1)
        let backup = try Data(contentsOf: backups[0])
        precondition(backup == damaged)
        print("Program import and persistence checks passed.")
    }
}
