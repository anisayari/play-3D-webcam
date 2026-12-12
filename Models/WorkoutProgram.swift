import Foundation

struct WorkoutProgram: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var notes: String
    var days: [WorkoutDay]
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        notes: String = "",
        days: [WorkoutDay] = [],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.notes = notes
        self.days = days
        self.createdAt = createdAt
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case notes
        case days
        case createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Program"
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        days = try container.decodeIfPresent([WorkoutDay].self, forKey: .days) ?? []
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    static func sample() -> WorkoutProgram {
        WorkoutProgram(
            name: "Simple Strength",
            notes: "3 days, full body",
            days: [
                WorkoutDay(name: "Day 1 - Push", exercises: [
                    WorkoutExercise(name: "Barbell bench press", sets: [
                        ExerciseSet(reps: 8, weight: 60),
                        ExerciseSet(reps: 8, weight: 60),
                        ExerciseSet(reps: 8, weight: 60)
                    ]),
                    WorkoutExercise(name: "Incline dumbbell press", sets: [
                        ExerciseSet(reps: 10, weight: 22.5),
                        ExerciseSet(reps: 10, weight: 22.5),
                        ExerciseSet(reps: 10, weight: 22.5)
                    ])
                ]),
                WorkoutDay(name: "Day 2 - Pull", exercises: [
                    WorkoutExercise(name: "Barbell row", sets: [
                        ExerciseSet(reps: 8, weight: 60),
                        ExerciseSet(reps: 8, weight: 60),
                        ExerciseSet(reps: 8, weight: 60)
                    ]),
                    WorkoutExercise(name: "Lat pulldown", sets: [
                        ExerciseSet(reps: 10, weight: 45),
                        ExerciseSet(reps: 10, weight: 45),
                        ExerciseSet(reps: 10, weight: 45)
                    ])
                ]),
                WorkoutDay(name: "Day 3 - Legs", exercises: [
                    WorkoutExercise(name: "Back squat", sets: [
                        ExerciseSet(reps: 5, weight: 80),
                        ExerciseSet(reps: 5, weight: 80),
                        ExerciseSet(reps: 5, weight: 80)
                    ]),
                    WorkoutExercise(name: "Romanian deadlift", sets: [
                        ExerciseSet(reps: 8, weight: 70),
                        ExerciseSet(reps: 8, weight: 70),
                        ExerciseSet(reps: 8, weight: 70)
                    ])
                ])
            ]
        )
    }
}

struct WorkoutDay: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var exercises: [WorkoutExercise]

    init(id: UUID = UUID(), name: String, exercises: [WorkoutExercise] = []) {
        self.id = id
        self.name = name
        self.exercises = exercises
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case exercises
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Day"
        exercises = try container.decodeIfPresent([WorkoutExercise].self, forKey: .exercises) ?? []
    }

    /// Publish once to the store, even for days containing thousands of sets.
    func resettingCheckmarks() -> WorkoutDay {
        var result = self
        for i in exercises.indices {
            for j in exercises[i].sets.indices where exercises[i].sets[j].isCompleted {
                result.exercises[i].sets[j].isCompleted = false
            }
        }
        return result
    }
}

struct WorkoutExercise: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var notes: String
    var sets: [ExerciseSet]
    var logs: [ExerciseLog]

    init(
        id: UUID = UUID(),
        name: String,
        notes: String = "",
        sets: [ExerciseSet] = [],
        logs: [ExerciseLog] = []
    ) {
        self.id = id
        self.name = name
        self.notes = notes
        self.sets = sets
        self.logs = logs
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case notes
        case sets
        case logs
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Exercise"
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        sets = try container.decodeIfPresent([ExerciseSet].self, forKey: .sets) ?? []
        logs = try container.decodeIfPresent([ExerciseLog].self, forKey: .logs) ?? []
    }

    var lastLog: ExerciseLog? {
        logs.max(by: { $0.date < $1.date })
    }

    var setsForLog: [ExerciseSet] {
        let completed = sets.filter(\.isCompleted)
        return completed.isEmpty ? sets : completed
    }

    var logsNewestFirst: [ExerciseLog] {
        logs.sorted { $0.date > $1.date }
    }
}

struct ExerciseSet: Codable, Hashable {
    var reps: Int
    var weight: Double
    var isCompleted: Bool

    init(reps: Int, weight: Double, isCompleted: Bool = false) {
        self.reps = reps
        self.weight = weight
        self.isCompleted = isCompleted
    }

    enum CodingKeys: String, CodingKey {
        case reps
        case weight
        case isCompleted
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        reps = try container.decodeIfPresent(Int.self, forKey: .reps) ?? 0
        weight = try container.decodeIfPresent(Double.self, forKey: .weight) ?? 0
        isCompleted = try container.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
    }
}

struct ExerciseLog: Identifiable, Codable, Hashable {
    var id: UUID
    var date: Date
    var sets: [ExerciseSet]
    var notes: String

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        sets: [ExerciseSet] = [],
        notes: String = ""
    ) {
        self.id = id
        self.date = date
        self.sets = sets
        self.notes = notes
    }

    enum CodingKeys: String, CodingKey {
        case id
        case date
        case sets
        case notes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try container.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        sets = try container.decodeIfPresent([ExerciseSet].self, forKey: .sets) ?? []
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
    }
}
