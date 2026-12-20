import SwiftUI
import SwiftData

struct RoutineListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutRoutine.createdAt, order: .reverse) private var routines: [WorkoutRoutine]
    @State private var created: WorkoutRoutine?

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.m) {
                VStack(alignment: .leading, spacing: Spacing.s) {
                    HStack {
                        Text("Your routines").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                        Spacer()
                        Text("\(routines.count) total").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                    }
                    if routines.isEmpty {
                        Text("No routines yet. Tap + to create one.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
                    }
                    ForEach(routines) { r in
                        NavigationLink { RoutineEditorView(routine: r) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(r.name.isEmpty ? "Untitled" : r.name).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                                    Text(summary(r)).font(AppFont.caption).foregroundStyle(AppColor.textSecondary).lineLimit(2)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(AppColor.textTertiary)
                            }
                            .padding(.vertical, Spacing.xs)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Duplicate", systemImage: "plus.square.on.square") { RoutineService.duplicate(r, context: context) }
                            Button("Delete", systemImage: "trash", role: .destructive) { RoutineService.delete(r, context: context) }
                        }
                        .swipeToDelete { RoutineService.delete(r, context: context) }
                    }
                }
                .card()
                Text("Swipe left to delete, or press and hold to duplicate.")
                    .font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
            }
            .padding(Spacing.l)
        }
        .appBackground()
        .navigationTitle("Routines")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { created = RoutineService.create(context: context, name: "") } label: { Image(systemName: "plus") }
                .accessibilityLabel("New routine")
            }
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
