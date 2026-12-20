import SwiftUI
import SwiftData

/// Workout tab: start a workout, routines, exercise library and history.
struct WorkoutHomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(ActiveWorkoutUI.self) private var ui
    @Query(sort: \WorkoutRoutine.createdAt, order: .reverse) private var routines: [WorkoutRoutine]
    @Query(filter: #Predicate<Workout> { $0.statusRaw == "inProgress" }) private var active: [Workout]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    Text("Workout").font(AppFont.title).foregroundStyle(AppColor.textPrimary)

                    if let w = active.first {
                        Button { ui.presented = w } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Workout in progress").font(AppFont.caption).foregroundStyle(AppColor.accentPrimary)
                                    Text(w.name).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                                }
                                Spacer()
                                Text("Resume").font(.system(size: 14, weight: .bold)).foregroundStyle(AppColor.accentPrimary)
                            }
                            .card()
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button("Start empty workout") { begin(nil) }.buttonStyle(PrimaryButtonStyle())
                    }

                    if !routines.isEmpty && active.isEmpty {
                        Text("Start from a routine").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                        ForEach(routines) { r in
                            Button { begin(r) } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(r.name).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                                        Text("\(r.exercises.count) exercises").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "play.fill").foregroundStyle(AppColor.accentPrimary)
                                }
                                .card()
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    link("Routines", "Build and edit your workout templates") { RoutineListView() }
                    link("Exercise library", "Browse, search and add your own") { ExerciseLibraryView() }
                    link("History", "Your finished workouts") { WorkoutHistoryView() }
                }
                .padding(Spacing.l)
            }
            .appBackground()
            .navigationBarHidden(true)
        }
    }

    private func begin(_ routine: WorkoutRoutine?) {
        RestTimerController.requestPermission()
        ui.presented = WorkoutService.start(context: context, routine: routine)
    }

    private func link<D: View>(_ title: String, _ subtitle: String, @ViewBuilder destination: @escaping () -> D) -> some View {
        NavigationLink { destination() } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                    Text(subtitle).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(AppColor.textTertiary)
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}
