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
        precondition(days[0].exercises[0].sets?.map(\.weight) == [45, 45, 45])
        precondition(days[1].exercises[0].sets?.map(\.reps) == [10, 10])
        let repeated = try decode("[\(simple),\(simple)]").map { $0.toProgram() }
        precondition(repeated[0].id != repeated[1].id)

        invalid("{}")
        invalid("[]")
        invalid(#"{"programs":[]}"#)
        invalid(#"{"name":"   "}"#)
        invalid(#"{"name":"A","days":"wrong type"}"#)
        invalid(#"{"programs":[{"name":"A"},{}]}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","sets":"3-4"}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","sets":-1}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","reps":-12}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","reps":" -6"}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","load":-10}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","load":"-2,5"}]}}"#)
        invalid(#"{"program_name":"A","sessions":{"Day":[{"exercise":"Row","load":"NaN"}]}}"#)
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
        try checkLoads()
        try checkHistory()
        try checkImportRecovery(current: saved, directory: directory, payload: Data(detailed.utf8))
        print("Program import and persistence checks passed.")
    }

    static func checkLoads() throws {
        let detailed = #"""
        {"program_name":"Split","schedule":{"Friday":"B","Monday":"B"},"sessions":{"B":[
          {"exercise":"Row","sets":2,"load":" 22,5 "},
          {"exercise":"Pull-up","sets":1,"load":"bodyweight"},
          {"exercise":"Bench","sets":1,"load":"70% 1RM"},
          {"exercise":"Press","sets":1,"load":"12.75"}
        ]}}
        """#
        let days = try decode(detailed)[0].toProgram().days
        precondition(days.count == 2 && days[0].id != days[1].id)
        for day in days {
            let weights = day.exercises.flatMap { $0.sets.map(\.weight) }
            precondition(weights == [22.5, 22.5, 0, 0, 12.75])
            precondition(day.exercises[2].notes.contains("70% 1RM"))
        }
    }

    static func checkHistory() throws {
        let first = ExerciseSet(reps: 8, weight: 20, isCompleted: true)
        let next = ExerciseSet(reps: 6, weight: 30, isCompleted: true)
        let planned = ExerciseSet(reps: 4, weight: 40)
        var exercise = WorkoutExercise(name: "Row", sets: [first, planned, next])
        let logged = exercise.setsForLog
        precondition(logged == [first, next])
        precondition(Formatters.setSummary(logged) == "8 @ 20 · 6 @ 30")
        precondition(Formatters.setSummary([first, first]) == "2x [8/8] @ 20")
        let earlier = ExerciseLog(date: Date(timeIntervalSince1970: 100), sets: [first])
        let later = ExerciseLog(date: Date(timeIntervalSince1970: 200), sets: logged)
        exercise.logs = [earlier, later]
        precondition(exercise.logsNewestFirst == [later, earlier])
        let day = WorkoutDay(name: "Monday", exercises: [exercise])
        let reset = day.resettingCheckmarks()
        precondition(reset.exercises[0].logs == exercise.logs)
        precondition(reset.exercises[0].sets.map(\.weight) == [20, 40, 30])
        precondition(reset.exercises[0].setsForLog == reset.exercises[0].sets)
        precondition(!reset.exercises[0].sets.contains(where: \.isCompleted))
        precondition(day.exercises[0].setsForLog == logged)
        let reloaded = try JSONDecoder().decode(WorkoutDay.self, from: JSONEncoder().encode(reset))
        precondition(reloaded == reset)
    }

    static func checkImportRecovery(current: AppData, directory: URL, payload: Data) throws {
        let folder = directory.appendingPathComponent("not-created-yet")
        let url = folder.appendingPathComponent("workout-data.json")
        var file = WorkoutFile(url: url)
        var snapshot = current
        do {
            snapshot = try file.importingPrograms(from: payload, into: snapshot)
            fatalError("Import accepted an unavailable destination")
        } catch {
            precondition(snapshot.programs == current.programs)
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        snapshot = try file.importingPrograms(from: payload, into: snapshot)
        let loaded = try file.load()
        // The on-disk ISO 8601 format stores whole seconds for createdAt.
        precondition(loaded.programs.count == current.programs.count + 1)
        for (stored, expected) in zip(loaded.programs, snapshot.programs) {
            precondition(abs(stored.createdAt.timeIntervalSince(expected.createdAt)) < 1)
            var normalized = expected
            normalized.createdAt = stored.createdAt
            precondition(stored == normalized)
        }
        precondition(loaded.programs.first?.name == "Split")
        precondition(Array(snapshot.programs.dropFirst()) == current.programs)
        precondition(loaded.selectedProgramId == current.selectedProgramId)
        let before = try Data(contentsOf: url)
        let mixed = Data(#"[{"name":"Beginner"},{"name":" "}]"#.utf8)
        do {
            snapshot = try file.importingPrograms(from: mixed, into: snapshot)
            fatalError("Import accepted an invalid batch")
        } catch ProgramImportError.emptyProgramName {
            precondition(Array(snapshot.programs.dropFirst()) == current.programs)
        }
        let after = try Data(contentsOf: url)
        precondition(before == after)
    }
}
