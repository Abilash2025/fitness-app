import SwiftUI
import SwiftData

@main
struct FitnessTrackerApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try AppSchema.makeContainer()
            SeedService.seedIfNeeded(context: container.mainContext)
        } catch {
            fatalError("Could not open the local database: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .preferredColorScheme(.dark)
                .tint(AppColor.accentPrimary)
        }
        .modelContainer(container)
    }
}
