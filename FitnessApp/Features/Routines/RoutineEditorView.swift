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

/// Searchable exercise list with a + / - toggle per row. Used for routines and for active workouts.
struct ExercisePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    let isAdded: (Exercise) -> Bool
    let add: (Exercise) -> Void
    let remove: (Exercise) -> Void
    @State private var query = ""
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

    private var filtered: [Exercise] {
        exercises.filter {
            ExerciseSearch.matches(name: $0.name, primary: $0.primaryMuscles, secondary: $0.secondaryMuscles,
                                   equipment: $0.equipment, query: query, muscle: nil, equipmentFilter: nil)
        }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { e in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.name).foregroundStyle(AppColor.textPrimary)
                        Text(e.primaryMuscles.map(\.displayName).joined(separator: ", "))
                            .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                    }
                    Spacer()
                    if isAdded(e) {
                        Button { remove(e); refresh += 1 } label: {
                            Image(systemName: "minus.circle.fill").font(.system(size: 26)).foregroundStyle(AppColor.danger)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Remove \(e.name)")
                    } else {
                        Button { add(e); refresh += 1 } label: {
                            Image(systemName: "plus.circle.fill").font(.system(size: 26)).foregroundStyle(AppColor.accentPrimary)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Add \(e.name)")
                    }
                }
                .id("\(e.id)-\(refresh)")
                .listRowBackground(AppColor.surface)
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .searchable(text: $query, prompt: "Search exercises")
            .navigationTitle("Add exercises")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
