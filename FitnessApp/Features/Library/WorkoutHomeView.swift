import SwiftUI
import SwiftData
import FitnessCore

/// Workout tab. Built from the same kind of cards as the Nutrition tab:
/// a summary card first, then titled cards with rows and an accent action at the bottom.
struct WorkoutHomeView: View {
    @Environment(\.modelContext) private var context
    @Environment(ActiveWorkoutUI.self) private var ui
    @Query(sort: \WorkoutRoutine.createdAt, order: .reverse) private var routines: [WorkoutRoutine]
    @Query(filter: #Predicate<Workout> { $0.statusRaw == "inProgress" }) private var active: [Workout]
    @Query(filter: #Predicate<Workout> { $0.statusRaw == "completed" }, sort: \Workout.startedAt, order: .reverse)
    private var finished: [Workout]

    private var thisWeek: [Workout] {
        let start = Date.now.addingTimeInterval(-7 * 86_400)
        return finished.filter { $0.startedAt >= start }
    }

    private func volume(_ w: Workout) -> Double {
        WorkoutMath.volume(w.exercises.flatMap { $0.sortedSets.map(\.performance) })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    Text("Workout").font(AppFont.title).foregroundStyle(AppColor.textPrimary)

                    summaryCard

                    if let w = active.first { inProgressCard(w) } else { startCard }

                    routinesCard
                    recentCard

                    NavigationLink { ExerciseLibraryView() } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Exercise library").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                                Text("Browse, search and add your own").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(AppColor.textTertiary)
                        }
                        .card()
                    }
                    .buttonStyle(.plain)
                }
                .padding(Spacing.l)
            }
            .appBackground()
            .navigationBarHidden(true)
        }
    }

    // MARK: Cards

    private var summaryCard: some View {
        let week = thisWeek
        let time = week.reduce(0.0) { $0 + $1.timer.elapsed(at: .now) }
        let vol = week.reduce(0.0) { $0 + volume($1) }
        return VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Last 7 days").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xl) {
                stat("\(week.count)", week.count == 1 ? "workout" : "workouts")
                stat(WorkoutTimer.format(time).dropLast(3).description, "time")
                stat("\(Int(vol.rounded()))", "kg volume")
            }
        }
        .card()
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(AppFont.number(28)).foregroundStyle(AppColor.textPrimary)
            Text(label).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
        }
    }

    private func inProgressCard(_ w: Workout) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text("In progress").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                Spacer()
                TimelineView(.periodic(from: .now, by: 1)) { tl in
                    Text(WorkoutTimer.format(w.timer.elapsed(at: tl.date))).font(AppFont.number(15)).monospacedDigit()
                        .foregroundStyle(AppColor.accentPrimary)
                }
            }
            Text(w.name).font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            Button { ui.presented = w } label: {
                Label("Resume workout", systemImage: "play.fill").font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(AppColor.accentPrimary)
        }
        .card()
    }

    private var startCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Quick start").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
            Text("An empty workout you build as you go.").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            Button { begin(nil) } label: {
                Label("Start empty workout", systemImage: "plus").font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(AppColor.accentPrimary)
        }
        .card()
    }

    private var routinesCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text("Routines").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                Spacer()
                Text("\(routines.count)").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            }
            if routines.isEmpty {
                Text("No routines yet.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            }
            ForEach(routines) { r in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.name).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                        Text("\(r.exercises.count) exercises").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                    }
                    Spacer()
                    Button { begin(r) } label: {
                        Image(systemName: "play.circle.fill").font(.system(size: 28))
                            .foregroundStyle(active.isEmpty ? AppColor.accentPrimary : AppColor.textTertiary)
                    }
                    .disabled(!active.isEmpty)
                    .accessibilityLabel("Start \(r.name)")
                }
                .padding(.vertical, Spacing.xs)
            }
            NavigationLink { RoutineListView() } label: {
                Label(routines.isEmpty ? "Create a routine" : "Edit routines", systemImage: routines.isEmpty ? "plus" : "pencil")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(AppColor.accentPrimary)
        }
        .card()
    }

    private var recentCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text("Recent workouts").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                Spacer()
                Text("\(finished.count) total").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            }
            if finished.isEmpty {
                Text("Finished workouts show up here.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            }
            ForEach(finished.prefix(3)) { w in
                NavigationLink { WorkoutDetailView(workout: w) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(w.name).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                            Text("\(w.startedAt.formatted(date: .abbreviated, time: .omitted)) · \(WorkoutTimer.format(w.timer.elapsed(at: .now)).dropLast(3))")
                                .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                        }
                        Spacer()
                        Text("\(Int(volume(w).rounded())) kg").font(AppFont.number(16)).foregroundStyle(AppColor.textPrimary)
                    }
                    .padding(.vertical, Spacing.xs)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            NavigationLink { WorkoutHistoryView() } label: {
                Label("All history", systemImage: "clock.arrow.circlepath").font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(AppColor.accentPrimary)
        }
        .card()
    }

    private func begin(_ routine: WorkoutRoutine?) {
        RestTimerController.requestPermission()
        ui.presented = WorkoutService.start(context: context, routine: routine)
    }
}
