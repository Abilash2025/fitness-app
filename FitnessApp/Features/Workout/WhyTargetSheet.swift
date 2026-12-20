import SwiftUI
import SwiftData
import FitnessCore

/// Explains where the suggested weight and reps came from.
struct WhyTargetSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let workoutExercise: WorkoutExercise

    var body: some View {
        let rec = WorkoutService.recommendation(for: workoutExercise, context: context)
        let settings = WorkoutService.settings(context: context)
        let lower = WorkoutService.isLowerBody(workoutExercise.exerciseID, context: context)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    if let rec {
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Text("Suggested target").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                            Text(rec.text).font(AppFont.number(34)).foregroundStyle(AppColor.accentPrimary)
                        }
                        .card()
                        Text(rec.reason).font(AppFont.body).foregroundStyle(AppColor.textPrimary)
                    } else {
                        Text(settings.recommendationsEnabled
                             ? "No target yet. Finish this exercise once and the next session gets a suggestion."
                             : "Suggestions are turned off in Settings.")
                            .font(AppFont.body).foregroundStyle(AppColor.textSecondary)
                    }
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        Text("How targets work").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                        Text("Rep range \\(settings.repMin) to \\(settings.repMax). Hit the top of the range on every set and the weight goes up by \\(formatNumber(lower ? settings.lowerBodyIncrementKg : settings.upperBodyIncrementKg)) kg. Otherwise you add a rep. Miss your target twice in a row and the weight drops about 10 percent. Only ticked sets count, and nothing is filled in for you.")
                            .font(AppFont.body).foregroundStyle(AppColor.textSecondary)
                    }
                    .card()
                }
                .padding(Spacing.l)
            }
            .appBackground()
            .navigationTitle(workoutExercise.exerciseName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
