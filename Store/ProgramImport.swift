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
        name = (try? container.decode(String.self, forKey: .name)) ?? "Program"
        notes = try? container.decode(String.self, forKey: .notes)
        days = (try? container.decode([DayTemplate].self, forKey: .days)) ?? []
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

struct ProgramTemplateContainer: Codable {
    var programs: [ProgramTemplate]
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

        enum CodingKeys: String, CodingKey {
            case order
            case exercise
            case sets
            case reps
            case load
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            order = try? container.decode(Int.self, forKey: .order)
            exercise = (try? container.decode(String.self, forKey: .exercise)) ?? "Exercise"
            if let intValue = try? container.decode(Int.self, forKey: .sets) {
                sets = intValue
            } else if let stringValue = try? container.decode(String.self, forKey: .sets) {
                sets = Int(stringValue.filter(\.isNumber))
            } else {
                sets = nil
            }
            reps = try? container.decode(String.self, forKey: .reps)
            load = try? container.decode(String.self, forKey: .load)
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
        schedule = try? container.decode([String: String].self, forKey: .schedule)
        sessions = try? container.decode([String: [SessionExercise]].self, forKey: .sessions)
        nutritionRules = try? container.decode([String: String].self, forKey: .nutritionRules)
    }

    func toTemplate() -> ProgramTemplate {
        let notesText = buildProgramNotes()
        let notes = notesText.isEmpty ? nil : notesText
        let days = buildDays()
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

    private func buildDays() -> [ProgramTemplate.DayTemplate] {
        let sessionMap = sessions ?? [:]
        let scheduleEntries = orderedSchedule()
        if !scheduleEntries.isEmpty {
            return scheduleEntries.map { weekday, sessionName in
                let exercises = buildExercises(for: sessionName, from: sessionMap)
                return ProgramTemplate.DayTemplate(
                    name: "\(weekday) - \(sessionName)",
                    exercises: exercises
                )
            }
        }

        let fallback = sessionMap.keys.sorted()
        return fallback.map { sessionName in
            let exercises = buildExercises(for: sessionName, from: sessionMap)
            return ProgramTemplate.DayTemplate(name: sessionName, exercises: exercises)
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
        from sessionMap: [String: [SessionExercise]]
    ) -> [ProgramTemplate.ExerciseTemplate] {
        guard let sessionExercises = sessionMap[sessionName] else { return [] }
        let sorted = sessionExercises.sorted { ($0.order ?? 999) < ($1.order ?? 999) }
        return sorted.map { item in
            let repsValue = parseReps(from: item.reps)
            let setCount = item.sets ?? 0
            let sets = setCount > 0
                ? Array(repeating: ExerciseSet(reps: repsValue, weight: 0), count: setCount)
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

struct DetailedProgramContainer: Decodable {
    var programs: [DetailedProgramPayload]
}

enum ProgramImport {
    static func decodeTemplates(from data: Data) throws -> [ProgramTemplate] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        if let detailedContainer = try? decoder.decode(DetailedProgramContainer.self, from: data) {
            return detailedContainer.programs.map { $0.toTemplate() }
        }

        if let detailedArray = try? decoder.decode([DetailedProgramPayload].self, from: data) {
            return detailedArray.map { $0.toTemplate() }
        }

        if let detailed = try? decoder.decode(DetailedProgramPayload.self, from: data) {
            return [detailed.toTemplate()]
        }

        if let container = try? decoder.decode(ProgramTemplateContainer.self, from: data) {
            return container.programs
        }

        if let array = try? decoder.decode([ProgramTemplate].self, from: data) {
            return array
        }

        return [try decoder.decode(ProgramTemplate.self, from: data)]
    }
}
