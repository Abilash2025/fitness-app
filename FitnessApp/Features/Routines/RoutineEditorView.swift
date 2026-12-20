import SwiftUI
import SwiftData
import FitnessCore

struct RoutineEditorView: View {
    @Environment(\.modelContext) private var context
    @Bindable var routine: WorkoutRoutine
    @State private var showPicker = false

    var body: some View {
        List {
            Section("Routine") {
                TextField("Routine name", text: $routine.name, axis: .vertical)
                    .font(AppFont.heading)
                    .lineLimit(1...3)
                TextField("Notes", text: $routine.notes, axis: .vertical).lineLimit(1...4)
            }
            .listRowBackground(AppColor.surface)

            ForEach(routine.sortedExercises) { re in
                Section {
                    ForEach(re.sortedSets) { set in
                        SetRow(index: re.sortedSets.firstIndex(where: { $0 === set }) ?? 0, set: set)
                            .swipeActions {
                                Button("Delete", role: .destructive) { RoutineService.removeSet(re, set, context: context) }
                            }
                    }
                    Button { RoutineService.addSet(re, context: context) } label: {
                        Label("Add set", systemImage: "plus")
                    }
                } header: {
                    HStack {
                        Text(re.exerciseName).font(AppFont.heading).foregroundStyle(AppColor.textPrimary).textCase(nil)
                        Spacer()
                        Menu {
                            Button("Move up", systemImage: "arrow.up") { RoutineService.moveExercise(routine, re, by: -1, context: context) }
                            Button("Move down", systemImage: "arrow.down") { RoutineService.moveExercise(routine, re, by: 1, context: context) }
                            Button("Remove", systemImage: "trash", role: .destructive) { RoutineService.removeExercise(routine, re, context: context) }
                        } label: { Image(systemName: "ellipsis.circle").foregroundStyle(AppColor.textSecondary) }
                    .accessibilityLabel("Exercise options")
                    }
                }
                .listRowBackground(AppColor.surface)
            }

            Section {
                Button { showPicker = true } label: { Label("Add exercise", systemImage: "plus.circle.fill") }
            }
            .listRowBackground(AppColor.surface)
        }
        .scrollContentBackground(.hidden)
        .appBackground()
        .navigationTitle(routine.name.isEmpty ? "Routine" : routine.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPicker) { ExercisePickerSheet(routine: routine, context: context) }
    }
}

private struct SetRow: View {
    let index: Int
    @Bindable var set: RoutineSet

    var body: some View {
        HStack {
            Text("\(index + 1)").font(AppFont.number(15)).foregroundStyle(AppColor.textSecondary).frame(width: 24)
            Menu {
                ForEach(SetType.allCases, id: \.self) { t in Button(t.displayName) { set.type = t } }
            } label: { Chip(text: set.type.displayName, selected: set.type != .normal) }
            Spacer()
            Stepper(value: Binding(get: { set.targetReps ?? RoutineService.defaultReps },
                                   set: { RoutineService.setReps(set, $0) }), in: 1...InputLimits.reps.upperBound) {
                Text("\(set.targetReps ?? RoutineService.defaultReps) reps").foregroundStyle(AppColor.textPrimary)
            }
            .fixedSize()
        }
    }
}

/// Exercise list in the same style as the food list: search bar with a filter, All / Recent / Custom tabs,
/// and a + / - button on each row. Used for routines and for active workouts.
struct ExercisePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query(filter: #Predicate<Workout> { $0.statusRaw == "completed" }, sort: \Workout.startedAt, order: .reverse)
    private var finished: [Workout]
    let isAdded: (Exercise) -> Bool
    let add: (Exercise) -> Void
    let remove: (Exercise) -> Void

    private enum Tab: String, CaseIterable, Identifiable { case all = "All", recent = "Recent", custom = "Custom"
        var id: String { rawValue } }

    @State private var tab: Tab = .all
    @State private var query = ""
    @State private var muscle: MuscleGroup?
    @State private var refresh = 0   // forces rows to re-evaluate isAdded after a tap

    init(routine: WorkoutRoutine, context: ModelContext) {
        isAdded = { e in routine.exercises.contains { $0.exerciseID == e.id } }
        add = { e in RoutineService.addExercise(routine, exercise: e, context: context) }
        remove = { e in RoutineService.removeExercise(routine, exercise: e, context: context) }
    }

    init(workout: Workout, context: ModelContext) {
        isAdded = { e in workout.exercises.contains { $0.exerciseID == e.id } }
        add = { e in WorkoutService.addExercise(workout, exercise: e, context: context) }
        remove = { e in WorkoutService.removeExercise(workout, exercise: e, context: context) }
    }

    /// Exercise ids from your finished workouts, most recently used first.
    private var recentOrder: [UUID] {
        var seen = Set<UUID>(), order: [UUID] = []
        for w in finished { for we in w.exercises where seen.insert(we.exerciseID).inserted { order.append(we.exerciseID) } }
        return order
    }

    private var shown: [Exercise] {
        var list = exercises.filter {
            ExerciseSearch.matches(name: $0.name, primary: $0.primaryMuscles, secondary: $0.secondaryMuscles,
                                   equipment: $0.equipment, query: query, muscle: muscle, equipmentFilter: nil)
        }
        switch tab {
        case .all: break
        case .custom: list = list.filter(\.isCustom)
        case .recent:
            let rank = Dictionary(uniqueKeysWithValues: recentOrder.enumerated().map { ($1, $0) })
            list = list.filter { rank[$0.id] != nil }.sorted { (rank[$0.id] ?? 0) < (rank[$1.id] ?? 0) }
        }
        return list
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                List {
                    ForEach(shown) { e in row(e) }
                    if shown.isEmpty {
                        Text(tab == .recent ? "Exercises from your finished workouts show up here." : "No exercises found.")
                            .foregroundStyle(AppColor.textSecondary).listRowBackground(Color.clear)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
            .appBackground()
            .navigationBarHidden(true)
        }
    }

    private var header: some View {
        VStack(spacing: Spacing.m) {
            HStack(spacing: Spacing.m) {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 18, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                }
                .accessibilityLabel("Close")
                HStack(spacing: Spacing.s) {
                    Image(systemName: "magnifyingglass").foregroundStyle(AppColor.textSecondary)
                    TextField("Search all exercises…", text: $query)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .foregroundStyle(AppColor.textPrimary)
                    Menu {
                        Picker("Muscle", selection: $muscle) {
                            Text("All muscles").tag(MuscleGroup?.none)
                            ForEach(MuscleGroup.allCases, id: \.self) { Text($0.displayName).tag(MuscleGroup?.some($0)) }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .font(.system(size: 22))
                            .foregroundStyle(muscle == nil ? AppColor.textSecondary : AppColor.accentEnergy)
                    }
                    .accessibilityLabel("Filter by muscle")
                }
                .padding(.horizontal, Spacing.m).padding(.vertical, 10)
                .background(AppColor.surfaceRaised, in: Capsule())
            }
            HStack(spacing: 0) {
                ForEach(Tab.allCases) { t in
                    Button { tab = t } label: {
                        Text(t.rawValue).font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(tab == t ? AppColor.background : AppColor.textPrimary)
                            .frame(maxWidth: .infinity).padding(.vertical, 9)
                            .background(tab == t ? AppColor.textPrimary : .clear, in: Capsule())
                    }
                }
            }
            .padding(3)
            .background(AppColor.surface, in: Capsule())
        }
        .padding(.horizontal, Spacing.l).padding(.vertical, Spacing.m)
    }

    private func row(_ e: Exercise) -> some View {
        HStack(spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: 2) {
                Text(e.name).font(.system(size: 17, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                    .multilineTextAlignment(.leading)
                Text(([e.primaryMuscles.map(\.displayName).joined(separator: ", "), e.equipment]).filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.system(size: 15)).foregroundStyle(AppColor.textSecondary)
            }
            Spacer(minLength: Spacing.s)
            if isAdded(e) {
                Button { remove(e); refresh += 1 } label: {
                    Image(systemName: "minus.circle.fill").font(.system(size: 28)).foregroundStyle(AppColor.danger)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Remove \(e.name)")
            } else {
                Button { add(e); refresh += 1 } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 28)).foregroundStyle(AppColor.accentPrimary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Add \(e.name)")
            }
        }
        .padding(.vertical, 4)
        .id("\(e.id)-\(refresh)")
        .listRowBackground(Color.clear)
        .listRowSeparatorTint(AppColor.border)
    }
}
