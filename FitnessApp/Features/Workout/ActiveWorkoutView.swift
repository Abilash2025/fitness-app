import SwiftUI
import SwiftData
import FitnessCore

struct ActiveWorkoutView: View {
    @Environment(\.modelContext) private var context
    @Environment(ActiveWorkoutUI.self) private var ui
    @Environment(RestTimerController.self) private var rest
    @Query private var settings: [AppSettings]
    @Bindable var workout: Workout

    @State private var showPicker = false
    @State private var showFinishOptions = false
    @State private var summary: WorkoutSummary?

    private var restSeconds: Int { settings.first?.restSeconds ?? 90 }

    var body: some View {
        Group {
            if let summary {
                WorkoutSummaryView(summary: summary) { rest.stop(); ui.presented = nil }
            } else {
                content
            }
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: Spacing.l) {
                    ForEach(workout.sortedExercises) { we in
                        ExerciseCard(workoutExercise: we, restSeconds: restSeconds)
                    }
                    Button { showPicker = true } label: { Label("Add exercise", systemImage: "plus") }
                        .buttonStyle(OutlineButtonStyle())
                    TextField("Workout notes", text: $workout.notes, axis: .vertical)
                        .lineLimit(1...4)
                        .padding(Spacing.m)
                        .background(AppColor.surface, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
                }
                .padding(Spacing.l)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .appBackground()
        .safeAreaInset(edge: .bottom) { RestBanner() }
        .sheet(isPresented: $showPicker) { ExercisePickerSheet(workout: workout, context: context) }
        .confirmationDialog("Finish this workout?", isPresented: $showFinishOptions, titleVisibility: .visible) {
            if WorkoutService.hasLoggedSets(workout) {
                Button("Finish and save") {
                    rest.stop()
                    summary = WorkoutService.finish(workout, context: context)
                }
            }
            Button("Discard workout", role: .destructive) {
                rest.stop()
                let w = workout
                ui.presented = nil
                WorkoutService.discard(w, context: context)
            }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text(WorkoutService.hasLoggedSets(workout)
                 ? "Sets you didn't tick are not saved."
                 : "Nothing is logged yet, so this workout can't be saved. You can discard it or keep going.")
        }
    }

    private var header: some View {
        HStack(spacing: Spacing.m) {
            Button { ui.presented = nil } label: {
                Image(systemName: "chevron.down").font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(AppColor.textPrimary).frame(width: 36, height: 36)
            }
            .accessibilityLabel("Minimise workout")
            VStack(alignment: .leading, spacing: 2) {
                TextField("Workout name", text: $workout.name).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                TimelineView(.periodic(from: .now, by: 1)) { tl in
                    Text(WorkoutTimer.format(workout.timer.elapsed(at: tl.date)))
                        .font(AppFont.number(15)).monospacedDigit()
                        .foregroundStyle(workout.timer.isPaused ? AppColor.accentEnergy : AppColor.accentPrimary)
                }
            }
            Spacer()
            Button {
                var t = workout.timer
                if t.isPaused { t.resume(at: .now) } else { t.pause(at: .now) }
                workout.timer = t
                try? context.save()
            } label: {
                Image(systemName: workout.timer.isPaused ? "play.fill" : "pause.fill")
                    .foregroundStyle(AppColor.textPrimary).frame(width: 36, height: 36)
                    .background(AppColor.surfaceRaised, in: Circle())
            }
            .accessibilityLabel(workout.timer.isPaused ? "Resume timer" : "Pause timer")
            Button("Finish") { showFinishOptions = true }
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(AppColor.onAccent)
                .padding(.horizontal, Spacing.l).padding(.vertical, Spacing.s)
                .background(AppColor.accentPrimary, in: Capsule())
        }
        .padding(.horizontal, Spacing.l).padding(.vertical, Spacing.m)
    }
}

private struct RestBanner: View {
    @Environment(RestTimerController.self) private var rest
    var body: some View {
        if let t = rest.timer {
            TimelineView(.periodic(from: .now, by: 0.5)) { tl in
                HStack(spacing: Spacing.m) {
                    Image(systemName: "timer").foregroundStyle(AppColor.accentSecondary)
                    Text(t.isFinished(at: tl.date) ? "Rest over" : "Rest \(RestTimer.format(t.remaining(at: tl.date)))")
                        .font(AppFont.number(17)).monospacedDigit().foregroundStyle(AppColor.textPrimary)
                    Spacer()
                    Button("-15s") { rest.adjust(by: -15) }
                    Button("+15s") { rest.adjust(by: 15) }
                    Button("Skip") { rest.stop() }.foregroundStyle(AppColor.accentPrimary)
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppColor.textSecondary)
                .padding(Spacing.m)
                .background(AppColor.surfaceRaised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).stroke(AppColor.border, lineWidth: 1))
                .padding(.horizontal, Spacing.l).padding(.bottom, Spacing.s)
            }
        }
    }
}

private struct ExerciseCard: View {
    @Environment(\.modelContext) private var context
    @Bindable var workoutExercise: WorkoutExercise
    let restSeconds: Int
    @Query private var settings: [AppSettings]
    @State private var showWhy = false
    @State private var notice: String?

    private func label(for set: WorkoutSet) -> String {
        if set.type == .warmup { return "W" }
        let working = workoutExercise.sortedSets.filter { $0.type != .warmup }
        return "\((working.firstIndex(where: { $0 === set }) ?? 0) + 1)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack {
                Text(workoutExercise.exerciseName).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                if settings.first?.recommendationsEnabled ?? true {
                    Button { showWhy = true } label: {
                        Image(systemName: "questionmark.circle").foregroundStyle(AppColor.accentSecondary)
                    }
                    .accessibilityLabel("Why this target?")
                }
                Spacer()
                Menu {
                    Button("Add set", systemImage: "plus") { WorkoutService.addSet(workoutExercise, context: context) }
                    if settings.first?.warmupSuggestionsEnabled ?? true {
                        Button("Add warm-up sets", systemImage: "flame") {
                            notice = WorkoutService.addWarmups(workoutExercise, context: context)
                        }
                    }
                    if let w = workoutExercise.workout {
                        Button("Remove exercise", systemImage: "trash", role: .destructive) {
                            WorkoutService.removeExercise(w, workoutExercise, context: context)
                        }
                    }
                } label: { Image(systemName: "ellipsis.circle").foregroundStyle(AppColor.textSecondary) }
                .accessibilityLabel("Exercise options")
            }
            HStack {
                Text("SET").frame(width: 34, alignment: .leading)
                Text("PREVIOUS").frame(maxWidth: .infinity, alignment: .leading)
                Text("KG").frame(width: 64)
                Text("REPS").frame(width: 56)
                Spacer().frame(width: 40)
            }
            .font(.system(size: 10, weight: .semibold)).foregroundStyle(AppColor.textTertiary)

            ForEach(workoutExercise.sortedSets) { set in
                SetRow(set: set, label: label(for: set), restSeconds: restSeconds, onDelete: {
                    WorkoutService.removeSet(workoutExercise, set, context: context)
                })
                .swipeToDelete { WorkoutService.removeSet(workoutExercise, set, context: context) }
            }
            Button { WorkoutService.addSet(workoutExercise, context: context) } label: {
                Label("Add set", systemImage: "plus").font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(AppColor.textSecondary)
            if let notice { Text(notice).font(AppFont.caption).foregroundStyle(AppColor.textSecondary) }
        }
        .card()
        .sheet(isPresented: $showWhy) { WhyTargetSheet(workoutExercise: workoutExercise) }
    }
}

private struct SetRow: View {
    @Environment(\.modelContext) private var context
    @Environment(RestTimerController.self) private var rest
    @Bindable var set: WorkoutSet
    let label: String
    let restSeconds: Int
    let onDelete: () -> Void

    @State private var weightText = ""
    @State private var repsText = ""
    @State private var error: String?

    private var previousText: String {
        guard let w = set.previousWeight, let r = set.previousReps else { return "-" }
        return PreviousSet(weight: w, reps: r).text
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: Spacing.xs) {
                Menu {
                    ForEach(SetType.allCases, id: \.self) { t in
                        Button(t.displayName) { WorkoutService.setType(set, t, context: context) }
                    }
                    Button("Delete set", role: .destructive, action: onDelete)
                } label: {
                    Text(label).font(AppFont.number(15))
                        .foregroundStyle(set.type == .normal ? AppColor.textPrimary : AppColor.accentEnergy)
                        .frame(width: 34, alignment: .leading)
                }
                Text(previousText).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading).lineLimit(1)
                field($weightText, placeholder: placeholder(set.targetWeight ?? set.previousWeight), width: 64, keyboard: .decimalPad)
                field($repsText, placeholder: placeholder(set.targetReps.map(Double.init) ?? set.previousReps.map(Double.init)),
                      width: 56, keyboard: .numberPad)
                Button(action: toggle) {
                    Image(systemName: set.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 28))
                        .foregroundStyle(set.isCompleted ? AppColor.accentPrimary : AppColor.textTertiary)
                        .frame(width: 40)
                }
                .accessibilityLabel(set.isCompleted ? "Mark set not done" : "Mark set done")
                .sensoryFeedback(trigger: set.isCompleted) { _, done in done ? .success : nil }
            }
            if set.type != .normal {
                Text(set.type.displayName).font(.system(size: 10)).foregroundStyle(AppColor.accentEnergy)
            }
            if !set.isCompleted, set.targetReps != nil || set.targetWeight != nil {
                Text("Target " + [set.targetWeight.map { "\(formatNumber($0)) kg" }, set.targetReps.map { "\($0) reps" }]
                        .compactMap { $0 }.joined(separator: " × "))
                    .font(.system(size: 10)).foregroundStyle(AppColor.textTertiary)
            }
            if let error { Text(error).font(AppFont.caption).foregroundStyle(AppColor.danger) }
        }
        .onAppear {
            if let w = set.weight { weightText = formatNumber(w) }
            if let r = set.reps { repsText = String(r) }
        }
    }

    private func placeholder(_ v: Double?) -> String { v.map(formatNumber) ?? "0" }

    private func field(_ text: Binding<String>, placeholder: String, width: CGFloat, keyboard: UIKeyboardType) -> some View {
        TextField(placeholder, text: text)
            .keyboardType(keyboard)
            .multilineTextAlignment(.center)
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(AppColor.textPrimary)
            .frame(width: width, height: 38)
            .background(AppColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .disabled(set.isCompleted)
            .opacity(set.isCompleted ? 0.6 : 1)
    }

    private func toggle() {
        if set.isCompleted {
            WorkoutService.uncomplete(set, context: context)
            return
        }
        error = WorkoutService.complete(set, weightText: weightText, repsText: repsText, context: context)
        if error == nil {
            if let w = set.weight { weightText = formatNumber(w) }
            if let r = set.reps { repsText = String(r) }
            rest.start(seconds: restSeconds)
        }
    }
}
