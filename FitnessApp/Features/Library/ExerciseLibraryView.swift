import SwiftUI
import SwiftData
import FitnessCore

struct ExerciseLibraryView: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var query = ""
    @State private var muscle: MuscleGroup?
    @State private var equipment: String?
    @State private var showAdd = false

    private var equipmentOptions: [String] {
        Array(Set(exercises.map(\.equipment).filter { !$0.isEmpty })).sorted()
    }

    private var filtered: [Exercise] {
        exercises.filter {
            ExerciseSearch.matches(name: $0.name, primary: $0.primaryMuscles, secondary: $0.secondaryMuscles,
                                   equipment: $0.equipment, query: query, muscle: muscle, equipmentFilter: equipment)
        }
    }

    var body: some View {
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.s) {
                        Menu {
                            Button("All muscles") { muscle = nil }
                            ForEach(MuscleGroup.allCases, id: \.self) { m in
                                Button(m.displayName) { muscle = m }
                            }
                        } label: { Chip(text: muscle?.displayName ?? "Muscle", selected: muscle != nil) }
                        Menu {
                            Button("All equipment") { equipment = nil }
                            ForEach(equipmentOptions, id: \.self) { e in Button(e) { equipment = e } }
                        } label: { Chip(text: equipment ?? "Equipment", selected: equipment != nil) }
                    }
                }
                .listRowInsets(EdgeInsets())
            }
            .listRowBackground(Color.clear)

            Section("\(filtered.count) exercises") {
                ForEach(filtered) { e in
                    NavigationLink { ExerciseDetailView(exercise: e) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(e.name).foregroundStyle(AppColor.textPrimary)
                            Text(subtitle(e)).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                        }
                    }
                }
            }
            .listRowBackground(AppColor.surface)
        }
        .scrollContentBackground(.hidden)
        .appBackground()
        .navigationTitle("Exercises")
        .searchable(text: $query, prompt: "Search exercises")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) { ExerciseEditorSheet(exercise: nil) }
        .overlay {
            if filtered.isEmpty { Text("No exercises match.").foregroundStyle(AppColor.textSecondary) }
        }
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
