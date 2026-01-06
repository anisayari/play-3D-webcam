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
