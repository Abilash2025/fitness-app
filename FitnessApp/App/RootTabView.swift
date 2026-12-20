import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            PlaceholderScreen(title: "Home", milestone: "Dashboard arrives in Milestone 2")
                .tabItem { Label("Home", systemImage: "house") }
            PlaceholderScreen(title: "Workout", milestone: "Routines and tracking arrive in Milestones 4 and 5")
                .tabItem { Label("Workout", systemImage: "dumbbell") }
            PlaceholderScreen(title: "Nutrition", milestone: "Arrives in Milestone 7")
                .tabItem { Label("Nutrition", systemImage: "fork.knife") }
            PlaceholderScreen(title: "Progress", milestone: "Arrives in Milestone 8")
                .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }
            PlaceholderScreen(title: "Profile", milestone: "Arrives in Milestone 2")
                .tabItem { Label("Profile", systemImage: "person") }
        }
    }
}
