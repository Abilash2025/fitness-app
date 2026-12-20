import SwiftUI
import SwiftData
import FitnessCore

struct WorkoutHistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.statusRaw == "completed" }, sort: \Workout.startedAt, order: .reverse)
    private var workouts: [Workout]

    var body: some View {
        List {
            if workouts.isEmpty {
                Text("No finished workouts yet.").foregroundStyle(AppColor.textSecondary).listRowBackground(Color.clear)
            }
            ForEach(workouts) { w in
                NavigationLink { WorkoutDetailView(workout: w) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(w.name).foregroundStyle(AppColor.textPrimary)
                        Text("\(w.startedAt.formatted(date: .abbreviated, time: .shortened)) · \(WorkoutTimer.format(w.timer.elapsed(at: .now))) · \(Int(volume(w))) kg")
                            .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                    }
                }
            }
            .onDelete { idx in
                for i in idx { context.delete(workouts[i]) }
                try? context.save()
            }
            .listRowBackground(AppColor.surface)
        }
        .scrollContentBackground(.hidden)
        .appBackground()
        .navigationTitle("History")
    }

    private func volume(_ w: Workout) -> Double {
        WorkoutMath.volume(w.exercises.flatMap { $0.sortedSets.map(\.performance) })
    }
}

struct WorkoutDetailView: View {
    let workout: Workout
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Text(workout.startedAt.formatted(date: .complete, time: .shortened))
                    .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                ForEach(workout.sortedExercises) { we in
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        Text(we.exerciseName).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                        ForEach(we.sortedSets) { s in
                            HStack {
                                Text(s.type == .warmup ? "W" : s.type == .normal ? "\(s.order + 1)" : s.type.displayName)
                                    .foregroundStyle(AppColor.textSecondary).frame(width: 70, alignment: .leading)
                                Text("\(formatNumber(s.weight ?? 0)) kg × \(s.reps ?? 0)").foregroundStyle(AppColor.textPrimary)
                                Spacer()
                            }
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                        }
                    }
                    .card()
                }
                if !workout.notes.isEmpty {
                    Text(workout.notes).font(AppFont.body).foregroundStyle(AppColor.textSecondary).card()
                }
            }
            .padding(Spacing.l)
        }
        .appBackground()
        .navigationTitle(workout.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
