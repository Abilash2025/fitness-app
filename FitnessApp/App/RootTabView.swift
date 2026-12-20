import SwiftUI
import SwiftData
import FitnessCore

struct RootTabView: View {
    @State private var ui = ActiveWorkoutUI()
    @State private var rest = RestTimerController()

    var body: some View {
        TabView {
            DashboardView().miniWorkoutBar()
                .tabItem { Label("Home", systemImage: "house") }
            WorkoutHomeView()
                .tabItem { Label("Workout", systemImage: "dumbbell") }
            PlaceholderScreen(title: "Nutrition", milestone: "Arrives in Milestone 7").miniWorkoutBar()
                .tabItem { Label("Nutrition", systemImage: "fork.knife") }
            PlaceholderScreen(title: "Progress", milestone: "Arrives in Milestone 8").miniWorkoutBar()
                .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }
            ProfileView().miniWorkoutBar()
                .tabItem { Label("Profile", systemImage: "person") }
        }
        .fullScreenCover(item: $ui.presented) { w in
            ActiveWorkoutView(workout: w)
                .environment(ui)
                .environment(rest)
                .preferredColorScheme(.dark)
        }
        .environment(ui)
        .environment(rest)
    }
}

/// Shows a small bar above the tab bar while a workout is in progress, so you can jump back to it.
private struct MiniWorkoutBar: ViewModifier {
    @Environment(ActiveWorkoutUI.self) private var ui
    @Query(filter: #Predicate<Workout> { $0.statusRaw == "inProgress" }) private var active: [Workout]

    func body(content: Content) -> some View {
        content.safeAreaInset(edge: .bottom) {
            if let w = active.first, ui.presented == nil {
                Button { ui.presented = w } label: {
                    HStack {
                        Image(systemName: "dumbbell.fill").foregroundStyle(AppColor.accentPrimary)
                        Text(w.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                        Spacer()
                        TimelineView(.periodic(from: .now, by: 1)) { tl in
                            Text(WorkoutTimer.format(w.timer.elapsed(at: tl.date))).font(AppFont.number(15)).monospacedDigit()
                                .foregroundStyle(AppColor.accentPrimary)
                        }
                    }
                    .padding(Spacing.m)
                    .background(AppColor.surfaceRaised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).stroke(AppColor.border, lineWidth: 1))
                    .padding(.horizontal, Spacing.l).padding(.bottom, Spacing.s)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

extension View {
    func miniWorkoutBar() -> some View { modifier(MiniWorkoutBar()) }
}
