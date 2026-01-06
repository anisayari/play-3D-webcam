import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack {
                ProgramListView()
            }
            .tabItem {
                Label("Programs", systemImage: "square.stack.3d.up")
            }

            NavigationStack {
                ExerciseCatalogView()
            }
            .tabItem {
                Label("Exercises", systemImage: "list.bullet")
            }
        }
        .font(Theme.fontBody)
        .tint(Theme.fg)
    }
}

#Preview {
    RootView()
        .environmentObject(WorkoutStore())
}
