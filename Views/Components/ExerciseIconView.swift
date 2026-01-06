import SwiftUI
import UIKit

struct ExerciseIconView: View {
    let name: String
    var size: CGFloat = 24

    var body: some View {
        Group {
            if let image = UIImage(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: symbolName(for: name))
                    .resizable()
                    .scaledToFit()
                    .padding(4)
            }
        }
        .frame(width: size, height: size)
        .foregroundStyle(Theme.fg)
        .background(Theme.bg)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private func symbolName(for text: String) -> String {
        let lower = text.lowercased()
        if lower.contains("bike") || lower.contains("cycle") {
            return "bicycle"
        }
        if lower.contains("run") {
            return "figure.run"
        }
        if lower.contains("walk") {
            return "figure.walk"
        }
        return "dumbbell"
    }
}

#Preview {
    ExerciseIconView(name: "Barbell bench press", size: 28)
}
