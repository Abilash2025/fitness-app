import SwiftUI
import FitnessCore

/// Shown after finishing a workout, in the app's own palette.
struct WorkoutSummaryView: View {
    let summary: WorkoutSummary
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Text("Workout complete").font(AppFont.title).foregroundStyle(AppColor.textPrimary)
                Text(summary.name).font(AppFont.body).foregroundStyle(AppColor.textSecondary)

                HStack(spacing: Spacing.m) {
                    stat("Time", WorkoutTimer.format(summary.duration))
                    stat("Volume", "\(Int(summary.volume.rounded())) kg")
                }
                HStack(spacing: Spacing.m) {
                    stat("Exercises", "\(summary.exerciseCount)")
                    stat("Sets", "\(summary.setCount)")
                }

                if !summary.records.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        Label("New records", systemImage: "trophy.fill")
                            .font(AppFont.heading).foregroundStyle(AppColor.accentEnergy)
                        ForEach(summary.records, id: \.exerciseName) { r in
                            HStack {
                                Text(r.exerciseName).foregroundStyle(AppColor.textPrimary)
                                Spacer()
                                Text("\(formatNumber(r.weight)) kg × \(r.reps)").foregroundStyle(AppColor.textSecondary)
                            }
                            .font(.system(size: 15, weight: .medium))
                        }
                    }
                    .card()
                }

                ForEach(summary.exercises, id: \.name) { ex in
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        Text(ex.name).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                        ForEach(Array(ex.sets.enumerated()), id: \.offset) { _, s in
                            HStack {
                                Text(s.label).foregroundStyle(AppColor.textSecondary).frame(width: 90, alignment: .leading)
                                Text("\(formatNumber(s.weight)) kg × \(s.reps)").foregroundStyle(AppColor.textPrimary)
                                Spacer()
                            }
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                        }
                    }
                    .card()
                }

                Button("Done", action: onDone).buttonStyle(PrimaryButtonStyle())
            }
            .padding(Spacing.l)
        }
        .appBackground()
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            Text(value).font(AppFont.number(24)).foregroundStyle(AppColor.textPrimary)
        }
        .card()
    }
}
