import SwiftUI
import SwiftData
import FitnessCore

struct NutritionView: View {
    @Query private var targets: [DailyNutritionTarget]
    @State private var day = Date()
    @State private var addingMeal: MealType?

    private var isToday: Bool { Calendar.current.isDateInToday(day) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    HStack {
                        Text("Nutrition").font(AppFont.title).foregroundStyle(AppColor.textPrimary)
                        Spacer()
                    }
                    dayBar
                    DayMeals(day: day, target: ProfileService.currentTarget(targets, on: day)) { addingMeal = $0 }
                }
                .padding(Spacing.l)
            }
            .appBackground()
            .navigationBarHidden(true)
            .sheet(item: $addingMeal) { meal in FoodPickerSheet(meal: meal, day: day) }
        }
    }

    private var dayBar: some View {
        HStack {
            Button { shift(-1) } label: { Image(systemName: "chevron.left") }.accessibilityLabel("Previous day")
            Spacer()
            VStack(spacing: 0) {
                Text(isToday ? "Today" : day.formatted(.dateTime.weekday(.wide)))
                    .font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                Text(day.formatted(date: .abbreviated, time: .omitted)).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            }
            Spacer()
            Button { shift(1) } label: { Image(systemName: "chevron.right") }
                .disabled(isToday).accessibilityLabel("Next day")
        }
        .foregroundStyle(AppColor.textPrimary)
        .padding(Spacing.m)
        .background(AppColor.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }

    private func shift(_ days: Int) {
        if let d = Calendar.current.date(byAdding: .day, value: days, to: day), d <= Date() { day = d }
    }
}

extension MealType: Identifiable { public var id: String { rawValue } }

private struct DayMeals: View {
    @Environment(\.modelContext) private var context
    @Query private var entries: [MealEntry]
    let target: DailyNutritionTarget?
    let onAdd: (MealType) -> Void
    @State private var editing: MealEntry?

    init(day: Date, target: DailyNutritionTarget?, onAdd: @escaping (MealType) -> Void) {
        let r = NutritionService.dayRange(day)
        let start = r.start, end = r.end
        _entries = Query(filter: #Predicate<MealEntry> { $0.date >= start && $0.date < end }, sort: \MealEntry.date)
        self.target = target
        self.onAdd = onAdd
    }

    var body: some View {
        let totals = NutritionService.totals(entries)
        VStack(alignment: .leading, spacing: Spacing.l) {
            VStack(alignment: .leading, spacing: Spacing.m) {
                HStack(spacing: Spacing.l) {
                    ZStack {
                        Circle().stroke(AppColor.surfaceRaised, lineWidth: 10)
                        Circle().trim(from: 0, to: NutritionCalculator.progress(consumed: totals.kcal, target: target?.kcal ?? 0))
                            .stroke(AppColor.accentPrimary, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 0) {
                            Text("\(Int(totals.kcal.rounded()))").font(AppFont.number(24)).foregroundStyle(AppColor.textPrimary)
                            Text("kcal").font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                        }
                    }
                    .frame(width: 96, height: 96)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Target \(Int((target?.kcal ?? 0).rounded())) kcal").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
                        let left = (target?.kcal ?? 0) - totals.kcal
                        Text(left >= 0 ? "\(Int(left.rounded())) left" : "\(Int((-left).rounded())) over")
                            .font(AppFont.heading).foregroundStyle(left >= 0 ? AppColor.accentPrimary : AppColor.accentEnergy)
                    }
                }
                MacroBar(label: "Protein", value: totals.protein, target: target?.protein ?? 0, color: AppColor.accentPrimary)
                MacroBar(label: "Carbs", value: totals.carbs, target: target?.carbs ?? 0, color: AppColor.accentSecondary)
                MacroBar(label: "Fat", value: totals.fat, target: target?.fat ?? 0, color: AppColor.accentFat)
            }
            .card()

            ForEach(MealType.allCases) { meal in
                let items = entries.filter { $0.mealType == meal }
                VStack(alignment: .leading, spacing: Spacing.s) {
                    HStack {
                        Text(meal.displayName).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                        Spacer()
                        Text("\(Int(NutritionService.totals(items).kcal.rounded())) kcal")
                            .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                    }
                    ForEach(items) { e in
                        Button { editing = e } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(e.foodName).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                                    Text("\(formatNumber(e.quantity)) \(e.unit.symbol) · P \(Int(e.protein.rounded())) C \(Int(e.carbs.rounded())) F \(Int(e.fat.rounded()))")
                                        .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                                }
                                Spacer()
                                Text("\(Int(e.kcal.rounded()))").font(AppFont.number(16)).foregroundStyle(AppColor.textPrimary)
                            }
                            .padding(.vertical, Spacing.xs)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .swipeToDelete { NutritionService.delete(e, context: context) }
                    }
                    Button { onAdd(meal) } label: { Label("Add food", systemImage: "plus").font(.system(size: 14, weight: .semibold)) }
                        .foregroundStyle(AppColor.accentPrimary)
                }
                .card()
            }
        }
        .sheet(item: $editing) { LogFoodSheet(entry: $0) }
    }
}
