import SwiftUI
import FitnessCore

/// Deliberately light panel on the dark app: the "workout done" moment.
struct WorkoutSummaryView: View {
    let summary: WorkoutSummary
    let onDone: () -> Void

    var body: some View {
        ZStack {
            AppColor.paper.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    Text("Workout complete").font(AppFont.title).foregroundStyle(AppColor.ink)
                    Text(summary.name).font(AppFont.body).foregroundStyle(AppColor.ink.opacity(0.6))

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
                                    Text(r.exerciseName).foregroundStyle(AppColor.ink)
                                    Spacer()
                                    Text("\(formatNumber(r.weight)) kg × \(r.reps)").foregroundStyle(AppColor.ink.opacity(0.7))
                                }
                                .font(.system(size: 15, weight: .medium))
                            }
                        }
                    }
                    Button("Done", action: onDone)
                        .font(.system(size: 16, weight: .bold)).foregroundStyle(AppColor.paper)
                        .frame(maxWidth: .infinity).padding(.vertical, Spacing.m + 2)
                        .background(AppColor.ink, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .padding(Spacing.l)
            }
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(AppFont.caption).foregroundStyle(AppColor.ink.opacity(0.55))
            Text(value).font(AppFont.number(24)).foregroundStyle(AppColor.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
        .background(AppColor.ink.opacity(0.06), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}
