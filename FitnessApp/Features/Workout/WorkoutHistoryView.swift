import SwiftUI
import SwiftData
import FitnessCore

struct WorkoutHistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.statusRaw == "completed" }, sort: \Workout.startedAt, order: .reverse)
    private var workouts: [Workout]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s) {
                HStack {
                    Text("Finished workouts").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                    Spacer()
                    Text("\(workouts.count) total").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                }
                if workouts.isEmpty {
                    Text("No finished workouts yet.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
                }
                ForEach(workouts) { w in
                    NavigationLink { WorkoutDetailView(workout: w) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(w.name).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                                Text("\(w.startedAt.formatted(date: .abbreviated, time: .shortened)) · \(WorkoutTimer.format(w.timer.elapsed(at: .now)))")
                                    .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                            }
                            Spacer()
                            Text("\(Int(volume(w).rounded())) kg").font(AppFont.number(16)).foregroundStyle(AppColor.textPrimary)
                        }
                        .padding(.vertical, Spacing.xs)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .swipeToDelete {
                        context.delete(w)
                        try? context.save()
                    }
                }
            }
            .card()
            .padding(Spacing.l)
        }
        .appBackground()
        .navigationTitle("History")
    }

    private func volume(_ w: Workout) -> Double {
        WorkoutMath.volume(w.exercises.flatMap { $0.sortedSets.map(\.performance) })
    }
}

struct WorkoutDetailView: View {
    @Environment(\.modelContext) private var context
    @Bindable var workout: Workout
    @State private var editing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                if editing {
                    TextField("Workout name", text: $workout.name)
                        .font(AppFont.heading).padding(Spacing.m)
                        .background(AppColor.surfaceRaised, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
                    DatePicker("Date", selection: $workout.startedAt, in: ...Date.now)
                        .foregroundStyle(AppColor.textPrimary)
                } else {
                    Text(workout.startedAt.formatted(date: .complete, time: .shortened))
                        .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                }
                ForEach(workout.sortedExercises) { we in
                    ExerciseDetailCard(workoutExercise: we, editing: editing)
                }
                if editing {
                    TextField("Notes", text: $workout.notes, axis: .vertical).lineLimit(1...5)
                        .padding(Spacing.m)
                        .background(AppColor.surfaceRaised, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
                } else if !workout.notes.isEmpty {
                    Text(workout.notes).font(AppFont.body).foregroundStyle(AppColor.textSecondary).card()
                }
            }
            .padding(Spacing.l)
        }
        .scrollDismissesKeyboard(.interactively)
        .appBackground()
        .navigationTitle(workout.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(editing ? "Done" : "Edit") {
                    if editing { try? context.save() }
                    editing.toggle()
                }
            }
        }
    }
}

private struct ExerciseDetailCard: View {
    @Environment(\.modelContext) private var context
    @Bindable var workoutExercise: WorkoutExercise
    let editing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text(workoutExercise.exerciseName).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                Spacer()
                if editing, let w = workoutExercise.workout {
                    Button(role: .destructive) {
                        WorkoutService.removeExercise(w, workoutExercise, context: context)
                    } label: { Image(systemName: "trash").foregroundStyle(AppColor.danger) }
                    .accessibilityLabel("Remove exercise")
                }
            }
            ForEach(workoutExercise.sortedSets) { s in
                if editing {
                    EditableSetRow(set: s) { WorkoutService.removeFinishedSet(workoutExercise, s, context: context) }
                } else {
                    HStack {
                        Text(label(s)).foregroundStyle(AppColor.textSecondary).frame(width: 90, alignment: .leading)
                        Text("\(formatNumber(s.weight ?? 0)) kg × \(s.reps ?? 0)").foregroundStyle(AppColor.textPrimary)
                        Spacer()
                    }
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                }
            }
            if editing {
                Button { WorkoutService.addFinishedSet(workoutExercise, context: context) } label: {
                    Label("Add set", systemImage: "plus").font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(AppColor.textSecondary)
            }
        }
        .card()
    }

    private func label(_ s: WorkoutSet) -> String {
        switch s.type {
        case .warmup: return "W"
        case .normal: return "\(s.order + 1)"
        default: return s.type.displayName
        }
    }
}

private struct EditableSetRow: View {
    @Environment(\.modelContext) private var context
    @Bindable var set: WorkoutSet
    let onDelete: () -> Void
    @State private var weightText = ""
    @State private var repsText = ""
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: Spacing.s) {
                Menu {
                    ForEach(SetType.allCases, id: \.self) { t in Button(t.displayName) { set.type = t; try? context.save() } }
                } label: { Chip(text: set.type.displayName, selected: set.type != .normal) }
                Spacer()
                field($weightText, unit: "kg", keyboard: .decimalPad)
                field($repsText, unit: "reps", keyboard: .numberPad)
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "minus.circle.fill").font(.system(size: 24)).foregroundStyle(AppColor.danger)
                }
                .accessibilityLabel("Delete set")
            }
            if let error { Text(error).font(AppFont.caption).foregroundStyle(AppColor.danger) }
        }
        .onAppear {
            weightText = formatNumber(set.weight ?? 0)
            repsText = String(set.reps ?? 0)
        }
        .onChange(of: weightText) { _, _ in commit() }
        .onChange(of: repsText) { _, _ in commit() }
    }

    private func commit() {
        error = WorkoutService.editFinishedSet(set, weightText: weightText, repsText: repsText, context: context)
    }

    private func field(_ text: Binding<String>, unit: String, keyboard: UIKeyboardType) -> some View {
        HStack(spacing: 2) {
            TextField("0", text: text).keyboardType(keyboard).multilineTextAlignment(.trailing)
                .font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundStyle(AppColor.textPrimary)
                .frame(width: 56, height: 36)
                .background(AppColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            Text(unit).font(.system(size: 11)).foregroundStyle(AppColor.textTertiary)
        }
    }
}
