import SwiftUI
import SwiftData
import FitnessCore

struct ExerciseLibraryView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query(filter: #Predicate<Workout> { $0.statusRaw == "completed" }, sort: \Workout.startedAt, order: .reverse)
    private var finished: [Workout]
    @State private var tab: Tab = .all
    @State private var query = ""
    @State private var muscle: MuscleGroup?
    @State private var equipment: String?
    @State private var showAdd = false

    private enum Tab: String, CaseIterable, Identifiable { case all = "All", recent = "Recent", custom = "Custom"
        var id: String { rawValue } }

    private var equipmentOptions: [String] {
        Array(Set(exercises.map(\.equipment).filter { !$0.isEmpty })).sorted()
    }

    /// Exercise ids from finished workouts, most recently used first.
    private var recentOrder: [UUID] {
        var seen = Set<UUID>(), order: [UUID] = []
        for w in finished { for we in w.exercises where seen.insert(we.exerciseID).inserted { order.append(we.exerciseID) } }
        return order
    }

    private var filtered: [Exercise] {
        var list = exercises.filter {
            ExerciseSearch.matches(name: $0.name, primary: $0.primaryMuscles, secondary: $0.secondaryMuscles,
                                   equipment: $0.equipment, query: query, muscle: muscle, equipmentFilter: equipment)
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
        VStack(spacing: 0) {
            header
            List {
                ForEach(filtered) { e in
                    NavigationLink { ExerciseDetailView(exercise: e) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(e.name).font(.system(size: 17, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                            Text(subtitle(e)).font(.system(size: 15)).foregroundStyle(AppColor.textSecondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparatorTint(AppColor.border)
                }
                if filtered.isEmpty {
                    Text(emptyText).foregroundStyle(AppColor.textSecondary).listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .appBackground()
        .navigationBarHidden(true)
        .sheet(isPresented: $showAdd) { ExerciseEditorSheet(exercise: nil) }
    }

    private var emptyText: String {
        switch tab {
        case .recent: return "Exercises from your finished workouts show up here."
        case .custom: return "Exercises you create show up here."
        case .all: return "No exercises match."
        }
    }

    private var header: some View {
        VStack(spacing: Spacing.m) {
            HStack(spacing: Spacing.m) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundStyle(AppColor.textPrimary)
                }
                .accessibilityLabel("Back")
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
                        Picker("Equipment", selection: $equipment) {
                            Text("All equipment").tag(String?.none)
                            ForEach(equipmentOptions, id: \.self) { Text($0).tag(String?.some($0)) }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .font(.system(size: 22))
                            .foregroundStyle(muscle == nil && equipment == nil ? AppColor.textSecondary : AppColor.accentEnergy)
                    }
                    .accessibilityLabel("Filter")
                }
                .padding(.horizontal, Spacing.m).padding(.vertical, 10)
                .background(AppColor.surfaceRaised, in: Capsule())
                Button { showAdd = true } label: {
                    Image(systemName: "plus").font(.system(size: 20, weight: .semibold)).foregroundStyle(AppColor.accentPrimary)
                }
                .accessibilityLabel("New exercise")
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

    private func subtitle(_ e: Exercise) -> String {
        let muscles = e.primaryMuscles.map(\.displayName).joined(separator: ", ")
        return e.equipment.isEmpty ? muscles : "\(muscles) · \(e.equipment)"
    }
}

struct ExerciseDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let exercise: Exercise
    @State private var showEdit = false
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Text(exercise.name).font(AppFont.title).foregroundStyle(AppColor.textPrimary)
                if !exercise.equipment.isEmpty {
                    Text(exercise.equipment).font(AppFont.body).foregroundStyle(AppColor.textSecondary)
                }
                muscleBlock("Primary muscles", exercise.primaryMuscles, tint: AppColor.accentPrimary)
                if !exercise.secondaryMuscles.isEmpty {
                    muscleBlock("Secondary muscles", exercise.secondaryMuscles, tint: AppColor.textSecondary)
                }
                if !exercise.notes.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("Notes").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                        Text(exercise.notes).font(AppFont.body).foregroundStyle(AppColor.textPrimary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).card()
                }
                if let url = ExerciseSearch.videoURL(exercise.videoURL) {
                    Button { openURL(url) } label: {
                        Label("Watch video", systemImage: "play.circle")
                    }
                    .buttonStyle(OutlineButtonStyle())
                }
                if exercise.isCustom {
                    Button("Delete exercise", role: .destructive) { confirmDelete = true }
                        .foregroundStyle(AppColor.danger)
                    Text("Past workouts keep their own copy of this exercise's name.")
                        .font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
                }
            }
            .padding(Spacing.l)
        }
        .appBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button("Edit") { showEdit = true } }
        }
        .sheet(isPresented: $showEdit) { ExerciseEditorSheet(exercise: exercise) }
        .confirmationDialog("Delete this exercise?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                context.delete(exercise)
                try? context.save()
                dismiss()
            }
        }
    }

    private func muscleBlock(_ title: String, _ muscles: [MuscleGroup], tint: Color) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text(title).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            HStack { ForEach(muscles, id: \.self) { m in Chip(text: m.displayName).foregroundStyle(tint) } }
        }
        .frame(maxWidth: .infinity, alignment: .leading).card()
    }
}

/// Add a custom exercise, or edit an existing one (bundled exercises can have notes and a video added).
struct ExerciseEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var all: [Exercise]
    let exercise: Exercise?

    @State private var name = ""
    @State private var equipment = "Barbell"
    @State private var primary: Set<MuscleGroup> = []
    @State private var secondary: Set<MuscleGroup> = []
    @State private var video = ""
    @State private var notes = ""
    @State private var lower = false
    @State private var error: String?

    private static let equipmentChoices = ["Barbell", "Dumbbell", "Machine", "Cable", "Bodyweight", "Kettlebell", "Band", "Other"]
    private var isBundled: Bool { exercise.map { !$0.isCustom } ?? false }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Exercise name", text: $name).disabled(isBundled)
                    Picker("Equipment", selection: $equipment) {
                        ForEach(Self.equipmentChoices, id: \.self) { Text($0).tag($0) }
                    }
                    .disabled(isBundled)
                }
                if !isBundled {
                    Section("Primary muscles") { musclePicker($primary) }
                    Section("Secondary muscles") { musclePicker($secondary) }
                    Section { Toggle("Lower-body exercise", isOn: $lower) } footer: {
                        Text("Lower-body lifts progress in bigger weight steps.")
                    }
                }
                Section("Video link (opens in Safari)") {
                    TextField("https://", text: $video).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                }
                Section("Notes") { TextField("Cues, setup, tempo", text: $notes, axis: .vertical).lineLimit(2...6) }
                if let error { Section { Text(error).foregroundStyle(AppColor.danger) } }
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle(exercise == nil ? "New exercise" : "Edit exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
            .onAppear(perform: load)
        }
    }

    private func musclePicker(_ binding: Binding<Set<MuscleGroup>>) -> some View {
        ForEach(MuscleGroup.allCases, id: \.self) { m in
            Button {
                if binding.wrappedValue.contains(m) { binding.wrappedValue.remove(m) } else { binding.wrappedValue.insert(m) }
            } label: {
                HStack {
                    Text(m.displayName).foregroundStyle(AppColor.textPrimary)
                    Spacer()
                    if binding.wrappedValue.contains(m) { Image(systemName: "checkmark").foregroundStyle(AppColor.accentPrimary) }
                }
            }
        }
    }

    private func load() {
        guard let e = exercise else { return }
        name = e.name; equipment = e.equipment.isEmpty ? "Other" : e.equipment
        primary = Set(e.primaryMuscles); secondary = Set(e.secondaryMuscles)
        video = e.videoURL; notes = e.notes; lower = e.isLowerBody
    }

    private func save() {
        if let problem = ExerciseSearch.nameProblem(name, existing: all.map(\.name), editing: exercise?.name) {
            error = problem; return
        }
        if !isBundled && primary.isEmpty { error = "Choose at least one primary muscle."; return }
        if !video.trimmingCharacters(in: .whitespaces).isEmpty && ExerciseSearch.videoURL(video) == nil {
            error = "That video link doesn't look valid."; return
        }
        let order = MuscleGroup.allCases
        let p = order.filter(primary.contains), s = order.filter { secondary.contains($0) && !primary.contains($0) }
        let link = video.trimmingCharacters(in: .whitespaces)
        if let e = exercise {
            if !isBundled {
                e.name = name.trimmingCharacters(in: .whitespacesAndNewlines); e.equipment = equipment
                e.primaryMusclesRaw = p.map(\.rawValue); e.secondaryMusclesRaw = s.map(\.rawValue); e.isLowerBody = lower
            }
            e.videoURL = link; e.notes = notes
        } else {
            context.insert(Exercise(name: name.trimmingCharacters(in: .whitespacesAndNewlines), primary: p, secondary: s,
                                    equipment: equipment, videoURL: link, notes: notes, isCustom: true, isLowerBody: lower))
        }
        try? context.save()
        dismiss()
    }
}
