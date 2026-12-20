import SwiftUI
import SwiftData
import FitnessCore

struct DashboardView: View {
    @Query private var profiles: [UserProfile]
    @Query(sort: \WeightEntry.date) private var weights: [WeightEntry]
    @Query private var targets: [DailyNutritionTarget]
    @Query private var meals: [MealEntry]
    @Query private var workouts: [Workout]

    init() {
        let start = Calendar.current.startOfDay(for: .now)
        _meals = Query(filter: #Predicate<MealEntry> { $0.date >= start })
    }

    private var todayTotals: (kcal: Double, protein: Double, carbs: Double, fat: Double) {
        (meals.reduce(0) { $0 + $1.kcal }, meals.reduce(0) { $0 + $1.protein },
         meals.reduce(0) { $0 + $1.carbs }, meals.reduce(0) { $0 + $1.fat })
    }

    private var workoutsThisWeek: Int {
        let weekAgo = Date.now.addingTimeInterval(-7 * 86_400)
        return workouts.filter { $0.status == .completed && $0.startedAt >= weekAgo }.count
    }

    private var average: Double? {
        BodyMetrics.sevenDayAverage(weights.map { WeightPoint(date: $0.date, kg: $0.kg) }, now: .now)
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: .now)
        let part = h < 12 ? "Good morning" : (h < 18 ? "Good afternoon" : "Good evening")
        let name = profiles.first?.name ?? ""
        return name.isEmpty ? part : "\(part), \(name)"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    Text(greeting).font(AppFont.title).foregroundStyle(AppColor.textPrimary)

                    NavigationLink { WeightView() } label: { weightCard }
                        .buttonStyle(.plain)

                    nutritionCard

                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("This week").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                        Text("\(workoutsThisWeek) workout\(workoutsThisWeek == 1 ? "" : "s")")
                            .font(AppFont.number(28)).foregroundStyle(AppColor.textPrimary)
                        Text("Workout logging arrives in a later update.")
                            .font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                }
                .padding(Spacing.l)
            }
            .appBackground()
            .navigationBarHidden(true)
        }
    }

    private var weightCard: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Text("Weight, 7-day average").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12)).foregroundStyle(AppColor.textTertiary)
            }
            if let avg = average {
                Text(String(format: "%.1f kg", avg)).font(AppFont.number(34)).foregroundStyle(AppColor.accentPrimary)
            } else {
                Text("No entries this week").font(AppFont.heading).foregroundStyle(AppColor.textSecondary)
                Text("Tap to log your weight.").font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var nutritionCard: some View {
        let t = ProfileService.currentTarget(targets)
        let totals = todayTotals
        return VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Today's nutrition").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            HStack(alignment: .firstTextBaseline) {
                Text("\(Int(totals.kcal.rounded()))").font(AppFont.number(34)).foregroundStyle(AppColor.textPrimary)
                Text("/ \(Int((t?.kcal ?? 0).rounded())) kcal").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            }
            MacroBar(label: "Protein", value: totals.protein, target: t?.protein ?? 0, color: AppColor.accentPrimary)
            MacroBar(label: "Carbs", value: totals.carbs, target: t?.carbs ?? 0, color: AppColor.accentSecondary)
            MacroBar(label: "Fat", value: totals.fat, target: t?.fat ?? 0, color: AppColor.accentFat)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}
