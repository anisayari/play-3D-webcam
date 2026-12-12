import Foundation

enum Formatters {
    static let reps: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .none
        formatter.minimum = 0
        return formatter
    }()

    static let weight: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimum = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    static func setSummary(_ sets: [ExerciseSet]) -> String {
        guard let first = sets.first else { return "–" }
        func formatted(_ amount: Double) -> String {
            weight.string(from: NSNumber(value: amount)) ?? String(amount)
        }
        if sets.allSatisfy({ $0.weight == first.weight }) {
            let reps = sets.map { String($0.reps) }.joined(separator: "/")
            let load = first.weight > 0 ? " @ \(formatted(first.weight))" : ""
            return "\(sets.count)x [\(reps)]\(load)"
        }
        return sets.map { "\($0.reps) @ \(formatted($0.weight))" }.joined(separator: " · ")
    }
}
