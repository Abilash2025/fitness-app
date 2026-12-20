import SwiftUI
import SwiftData

struct RoutineListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutRoutine.createdAt, order: .reverse) private var routines: [WorkoutRoutine]
    @State private var newName = ""
    @State private var showNew = false
    @State private var created: WorkoutRoutine?

    var body: some View {
        List {
            if routines.isEmpty {
                Text("No routines yet. Tap + to create one.").foregroundStyle(AppColor.textSecondary)
                    .listRowBackground(Color.clear)
            }
            ForEach(routines) { r in
                NavigationLink { RoutineEditorView(routine: r) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.name).foregroundStyle(AppColor.textPrimary)
                        Text(summary(r)).font(AppFont.caption).foregroundStyle(AppColor.textSecondary).lineLimit(2)
                    }
                }
                .contextMenu {
                    Button("Duplicate", systemImage: "plus.square.on.square") { RoutineService.duplicate(r, context: context) }
                    Button("Delete", systemImage: "trash", role: .destructive) { RoutineService.delete(r, context: context) }
                }
                .swipeActions {
                    Button("Delete", role: .destructive) { RoutineService.delete(r, context: context) }
                    Button("Duplicate") { RoutineService.duplicate(r, context: context) }.tint(AppColor.accentSecondary)
                }
            }
            .listRowBackground(AppColor.surface)
        }
        .scrollContentBackground(.hidden)
        .appBackground()
        .navigationTitle("Routines")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { newName = ""; showNew = true } label: { Image(systemName: "plus") }
            }
        }
        .alert("New routine", isPresented: $showNew) {
            TextField("Name", text: $newName)
            Button("Create") { created = RoutineService.create(context: context, name: newName) }
            Button("Cancel", role: .cancel) {}
        }
        .navigationDestination(item: $created) { RoutineEditorView(routine: $0) }
    }

    private func summary(_ r: WorkoutRoutine) -> String {
        let ex = r.sortedExercises
        if ex.isEmpty { return "Empty" }
        let names = ex.prefix(3).map(\.exerciseName).joined(separator: ", ")
        return ex.count > 3 ? "\(names) +\(ex.count - 3) more" : names
    }
}
