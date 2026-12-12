import Foundation

struct ProgramTemplate: Codable {
    var name: String
    var notes: String?
    var days: [DayTemplate]

    struct DayTemplate: Codable {
        var name: String
        var exercises: [ExerciseTemplate]
    }

    struct ExerciseTemplate: Codable {
        var name: String
        var notes: String?
        var sets: [ExerciseSet]?
    }

    enum CodingKeys: String, CodingKey {
        case name
        case notes
        case days
    }

    init(name: String, notes: String? = nil, days: [DayTemplate]) {
        self.name = name
        self.notes = notes
        self.days = days
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        days = try container.decodeIfPresent([DayTemplate].self, forKey: .days) ?? []
    }

    func toProgram() -> WorkoutProgram {
        WorkoutProgram(
            name: name,
            notes: notes ?? "",
            days: days.map { day in
                WorkoutDay(
                    name: day.name,
                    exercises: day.exercises.map { exercise in
                        WorkoutExercise(
                            name: exercise.name,
                            notes: exercise.notes ?? "",
                            sets: exercise.sets ?? []
                        )
                    }
                )
            }
        )
    }
}

struct DetailedProgramPayload: Decodable {
    struct RestSeconds: Decodable {
        var compound: Int?
        var isolation: Int?
    }

    struct SessionExercise: Decodable {
        var order: Int?
        var exercise: String
        var sets: Int?
        var reps: String?
        var load: String?
        var weight: Double

        enum CodingKeys: String, CodingKey {
            case order
            case exercise
            case sets
            case reps
            case load
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            order = try container.decodeIfPresent(Int.self, forKey: .order)
            exercise = try container.decode(String.self, forKey: .exercise)
            if let text = try? container.decode(String.self, forKey: .sets) {
                guard let count = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)) else {
                    throw ProgramImportError.invalidCount
                }
                sets = count
            } else {
                sets = try container.decodeIfPresent(Int.self, forKey: .sets)
            }
            if let sets, sets < 0 {
                throw ProgramImportError.invalidCount
            }
            if let number = try? container.decode(Int.self, forKey: .reps) {
                reps = String(number)
            } else {
                reps = try container.decodeIfPresent(String.self, forKey: .reps)
            }
            if reps?.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("-") == true {
                throw ProgramImportError.invalidSet
            }
            if let number = try? container.decode(Double.self, forKey: .load) {
                load = String(number)
                weight = number
            } else {
                load = try container.decodeIfPresent(String.self, forKey: .load)
                // Keep qualitative targets such as "bodyweight" or "70% 1RM"
                // in the notes. Only a bare number is a weight.
                let text = load?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let parts = text.split(separator: ",", omittingEmptySubsequences: false)
                if parts.count == 2, (1...2).contains(parts[1].count), parts[1].allSatisfy(\.isNumber) {
                    weight = Double(text.replacingOccurrences(of: ",", with: ".")) ?? 0
                } else {
                    weight = Double(text) ?? 0
                }
            }
            guard weight.isFinite, weight >= 0 else {
                throw ProgramImportError.invalidSet
            }
        }
    }

    var programName: String
    var frequencyPerWeek: Int?
    var repRangeMainLifts: String?
    var repRangeAccessories: String?
    var rirTarget: String?
    var restSeconds: RestSeconds?
    var schedule: [String: String]?
    var sessions: [String: [SessionExercise]]?
    var nutritionRules: [String: String]?

    enum CodingKeys: String, CodingKey {
        case programName = "program_name"
        case frequencyPerWeek = "frequency_per_week"
        case repRangeMainLifts = "rep_range_main_lifts"
        case repRangeAccessories = "rep_range_accessories"
        case rirTarget = "rir_target"
        case restSeconds = "rest_seconds"
        case schedule
        case sessions
        case nutritionRules = "nutrition_rules"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard container.contains(.programName) else {
            throw DecodingError.keyNotFound(
                CodingKeys.programName,
                DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Missing program_name")
            )
        }
        programName = try container.decode(String.self, forKey: .programName)
        frequencyPerWeek = try? container.decode(Int.self, forKey: .frequencyPerWeek)
        repRangeMainLifts = try? container.decode(String.self, forKey: .repRangeMainLifts)
        repRangeAccessories = try? container.decode(String.self, forKey: .repRangeAccessories)
        rirTarget = try? container.decode(String.self, forKey: .rirTarget)
        restSeconds = try? container.decode(RestSeconds.self, forKey: .restSeconds)
        schedule = try container.decodeIfPresent([String: String].self, forKey: .schedule)
        sessions = try container.decode([String: [SessionExercise]].self, forKey: .sessions)
        nutritionRules = try? container.decode([String: String].self, forKey: .nutritionRules)
    }

    func toTemplate(remainingSets: inout Int) throws -> ProgramTemplate {
        let notesText = buildProgramNotes()
        let notes = notesText.isEmpty ? nil : notesText
        let days = try buildDays(remainingSets: &remainingSets)
        return ProgramTemplate(name: programName, notes: notes, days: days)
    }

    private func buildProgramNotes() -> String {
        var lines: [String] = []
        if let frequencyPerWeek {
            lines.append("Frequency per week: \(frequencyPerWeek)")
        }
        if let repRangeMainLifts, !repRangeMainLifts.isEmpty {
            lines.append("Main lifts reps: \(repRangeMainLifts)")
        }
        if let repRangeAccessories, !repRangeAccessories.isEmpty {
            lines.append("Accessories reps: \(repRangeAccessories)")
        }
        if let rirTarget, !rirTarget.isEmpty {
            lines.append("RIR target: \(rirTarget)")
        }
        if let restSeconds {
            if let compound = restSeconds.compound {
                lines.append("Rest (compound): \(compound)s")
            }
            if let isolation = restSeconds.isolation {
                lines.append("Rest (isolation): \(isolation)s")
            }
        }
        if let schedule, !schedule.isEmpty {
            let scheduleText = schedule
                .map { "\($0.key)=\($0.value)" }
                .sorted()
                .joined(separator: "; ")
            lines.append("Schedule: \(scheduleText)")
        }
        if let nutritionRules, !nutritionRules.isEmpty {
            for key in nutritionRules.keys.sorted() {
                if let value = nutritionRules[key] {
                    lines.append("Nutrition - \(key): \(value)")
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    private func buildDays(remainingSets: inout Int) throws -> [ProgramTemplate.DayTemplate] {
        let sessionMap = sessions ?? [:]
        let scheduleEntries = orderedSchedule()
        let names = scheduleEntries.isEmpty
            ? sessionMap.keys.sorted().map { ($0, $0) }
            : scheduleEntries.map { ("\($0.0) - \($0.1)", $0.1) }
        return try names.map { name, session in
            let exercises = try buildExercises(
                for: session, from: sessionMap, remainingSets: &remainingSets
            )
            return ProgramTemplate.DayTemplate(name: name, exercises: exercises)
        }
    }

    private func orderedSchedule() -> [(String, String)] {
        guard let schedule, !schedule.isEmpty else { return [] }
        let order = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
        return schedule.sorted { lhs, rhs in
            let leftIndex = order.firstIndex(where: { $0.caseInsensitiveCompare(lhs.key) == .orderedSame }) ?? 999
            let rightIndex = order.firstIndex(where: { $0.caseInsensitiveCompare(rhs.key) == .orderedSame }) ?? 999
            if leftIndex == rightIndex {
                return lhs.key < rhs.key
            }
            return leftIndex < rightIndex
        }
    }

    private func buildExercises(
        for sessionName: String,
        from sessionMap: [String: [SessionExercise]],
        remainingSets: inout Int
    ) throws -> [ProgramTemplate.ExerciseTemplate] {
        guard let sessionExercises = sessionMap[sessionName] else { return [] }
        let sorted = sessionExercises.sorted { ($0.order ?? 999) < ($1.order ?? 999) }
        return try sorted.map { item in
            let repsValue = parseReps(from: item.reps)
            let setCount = item.sets ?? 0
            guard max(1, setCount) <= remainingSets else { throw ProgramImportError.tooManySets }
            remainingSets -= max(1, setCount)
            let sets = setCount > 0
                ? Array(repeating: ExerciseSet(reps: repsValue, weight: item.weight), count: setCount)
                : nil
            let noteText = buildExerciseNotes(for: item)
            let noteValue = noteText.isEmpty ? nil : noteText
            return ProgramTemplate.ExerciseTemplate(
                name: item.exercise,
                notes: noteValue,
                sets: sets
            )
        }
    }

    private func buildExerciseNotes(for item: SessionExercise) -> String {
        var parts: [String] = []
        if let reps = item.reps, !reps.isEmpty {
            parts.append("Reps: \(reps)")
        }
        if let load = item.load, !load.isEmpty {
            parts.append("Load: \(load)")
        }
        return parts.joined(separator: " | ")
    }

    private func parseReps(from repsText: String?) -> Int {
        guard let repsText, !repsText.isEmpty else { return 0 }
        var digits = ""
        for char in repsText {
            if char.isNumber {
                digits.append(char)
            } else if !digits.isEmpty {
                break
            }
        }
        return Int(digits) ?? 0
    }
}

enum ProgramImportError: LocalizedError {
    case emptyDocument
    case emptyProgramName
    case invalidCount
    case tooManySets
    case invalidSet

    var errorDescription: String? {
        switch self {
        case .emptyDocument: return "No programs found in JSON."
        case .emptyProgramName: return "Each program needs a name."
        case .invalidCount: return "The number of sets must be a non-negative integer."
        case .tooManySets: return "A single import can contain at most 10,000 sets."
        case .invalidSet: return "Repetitions and weight must be finite, non-negative numbers."
        }
    }
}

enum ProgramImport {
    private enum Keys: String, CodingKey {
        case programs
        case programName = "program_name"
    }

    private enum Entry: Decodable {
        case simple(ProgramTemplate)
        case detailed(DetailedProgramPayload)

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: Keys.self)
            if container.contains(.programName) {
                self = .detailed(try DetailedProgramPayload(from: decoder))
            } else {
                self = .simple(try ProgramTemplate(from: decoder))
            }
        }
    }

    private struct Document: Decodable {
        let entries: [Entry]

        init(from decoder: Decoder) throws {
            if let container = try? decoder.container(keyedBy: Keys.self) {
                if container.contains(.programs) {
                    entries = try container.decode([Entry].self, forKey: .programs)
                } else {
                    entries = [try Entry(from: decoder)]
                }
            } else {
                entries = try [Entry](from: decoder)
            }
        }
    }

    static func decodeTemplates(from data: Data) throws -> [ProgramTemplate] {
        // Include repeated sessions and count each exercise without sets as one
        // slot, so a repeated list of empty exercises cannot grow unbounded.
        var remainingSets = 10_000
        let document = try JSONDecoder().decode(Document.self, from: data)
        guard !document.entries.isEmpty else { throw ProgramImportError.emptyDocument }
        return try document.entries.map { entry in
            let template: ProgramTemplate
            switch entry {
            case .simple(let value):
                template = value
                for day in value.days {
                    for exercise in day.exercises {
                        let sets = exercise.sets ?? []
                        guard max(1, sets.count) <= remainingSets else { throw ProgramImportError.tooManySets }
                        remainingSets -= max(1, sets.count)
                        if sets.contains(where: { $0.reps < 0 || !$0.weight.isFinite || $0.weight < 0 }) {
                            throw ProgramImportError.invalidSet
                        }
                    }
                }
            case .detailed(let value):
                template = try value.toTemplate(remainingSets: &remainingSets)
            }
            guard !template.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ProgramImportError.emptyProgramName
            }
            return template
        }
    }
}

extension WorkoutFile {
    /// Validate the complete batch and commit it before publishing it to the UI.
    mutating func importingPrograms(from raw: Data, into current: AppData) throws -> AppData {
        let templates = try ProgramImport.decodeTemplates(from: raw)
        var next = current
        next.programs.insert(contentsOf: templates.map { $0.toProgram() }, at: 0)
        try save(next)
        return next
    }
}
