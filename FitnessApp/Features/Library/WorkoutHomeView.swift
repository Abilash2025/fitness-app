import SwiftUI

/// Workout tab. Routines and active workouts arrive in later milestones; the library is available now.
struct WorkoutHomeView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    Text("Workout").font(AppFont.title).foregroundStyle(AppColor.textPrimary)
                    NavigationLink { ExerciseLibraryView() } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Exercise library").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                                Text("Browse, search and add your own").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(AppColor.textTertiary)
                        }
                        .card()
                    }
                    .buttonStyle(.plain)
                    Text("Routines and workout logging arrive in the next milestones.")
                        .font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
                }
                .padding(Spacing.l)
            }
            .appBackground()
            .navigationBarHidden(true)
        }
    }
}
