import SwiftUI
import SwiftData
import Charts
import FitnessCore

struct ProgressTabView: View {
    @Query(filter: #Predicate<Workout> { $0.statusRaw == "completed" }, sort: \Workout.startedAt)
    private var workouts: [Workout]
    @State private var section: Section = .overview

    private enum Section: String, CaseIterable, Identifiable {
        case overview = "Overview", lifts = "Lifts", body = "Body"
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.m) {
                    Picker("Section", selection: $section) {
                        ForEach(Section.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    switch section {
                    case .overview: OverviewSection(workouts: workouts)
                    case .lifts: LiftsSection(workouts: workouts)
                    case .body: BodySection()
                    }
                }
                .padding(Spacing.l)
            }
            .appBackground()
            .navigationTitle("Progress")
        }
    }
}

// MARK: Overview

private struct OverviewSection: View {
    let workouts: [Workout]
    @State private var month = Date()
    private let calendar = Calendar.current

    private var trained: Set<Date> { ProgressMath.trainedDays(workouts.map(\.startedAt), calendar: calendar) }
    private var buckets: [WeekBucket] {
        let points = workouts.map { DatedValue(date: $0.startedAt, value: ProgressData.volume($0)) }
        return ProgressMath.weeklyBuckets(points, weeks: 8, now: .now, calendar: calendar)
    }

    var body: some View {
        VStack(spacing: Spacing.m) {
            tiles
            volumeCard
            calendarCard
            recordsCard
        }
    }

    private var tiles: some View {
        HStack(spacing: Spacing.s) {
            tile("This week", "\(buckets.last?.workouts ?? 0)", "workouts")
            tile("Streak", "\(ProgressMath.currentStreak(trained: trained, now: .now, calendar: calendar))", "days")
            tile("All time", "\(workouts.count)", "workouts")
        }
    }

    private func tile(_ title: String, _ value: String, _ unit: String) -> some View {
        VStack(spacing: 2) {
            Text(title).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            Text(value).font(AppFont.number(26)).foregroundStyle(AppColor.textPrimary)
            Text(unit).font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private var volumeCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Weekly volume").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
            if workouts.isEmpty {
                Text("Finish a workout to see your volume.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            } else {
                Chart(buckets, id: \.weekStart) { b in
                    BarMark(x: .value("Week", b.weekStart, unit: .weekOfYear), y: .value("kg", b.volume))
                        .foregroundStyle(AppColor.accentPrimary)
                }
                .frame(height: 160)
                Text("Total weight lifted (weight × reps) per week, last 8 weeks.")
                    .font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var calendarCard: some View {
        VStack(spacing: Spacing.s) {
            HStack {
                Button { shift(-1) } label: { Image(systemName: "chevron.left") }.accessibilityLabel("Previous month")
                Spacer()
                Text(month, format: .dateTime.month(.wide).year()).font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                Spacer()
                Button { shift(1) } label: { Image(systemName: "chevron.right") }.accessibilityLabel("Next month")
            }
            .foregroundStyle(AppColor.textPrimary)
            let cells = monthCells()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                ForEach(Array(weekdayLetters().enumerated()), id: \.offset) { _, l in
                    Text(l).font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
                }
                ForEach(Array(cells.enumerated()), id: \.offset) { _, d in
                    dayCell(d)
                }
            }
        }
        .card()
    }

    @ViewBuilder private func dayCell(_ d: Date?) -> some View {
        if let d {
            let on = trained.contains(calendar.startOfDay(for: d))
            Text("\(calendar.component(.day, from: d))")
                .font(.system(size: 14, weight: on ? .bold : .regular))
                .foregroundStyle(on ? AppColor.onAccent : AppColor.textSecondary)
                .frame(width: 30, height: 30)
                .background(on ? AppColor.accentPrimary : Color.clear, in: Circle())
        } else {
            Color.clear.frame(width: 30, height: 30)
        }
    }

    private func shift(_ by: Int) {
        month = calendar.date(byAdding: .month, value: by, to: month) ?? month
    }

    private func weekdayLetters() -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    /// Leading blanks so the 1st lands on the right weekday, then every day of the month.
    private func monthCells() -> [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: month),
              let days = calendar.range(of: .day, in: .month, for: month) else { return [] }
        let weekday = calendar.component(.weekday, from: interval.start)
        let blanks = (weekday - calendar.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: blanks)
        for d in days {
            cells.append(calendar.date(byAdding: .day, value: d - 1, to: interval.start))
        }
        return cells
    }

    private var recordsCard: some View {
        let recs = ProgressData.records(in: workouts)
        return VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Personal records").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
            if recs.isEmpty {
                Text("Records appear once you've logged weighted sets.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            }
            ForEach(recs.prefix(10)) { r in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.name).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                        Text("Est. 1RM \(formatWeight(r.records.bestEstimatedOneRepMax ?? 0)) kg")
                            .font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                    }
                    Spacer()
                    Text("\(formatWeight(r.records.heaviestWeight ?? 0)) kg").font(AppFont.number(16)).foregroundStyle(AppColor.accentPrimary)
                }
                .padding(.vertical, 2)
            }
            if recs.count > 10 {
                Text("Showing the 10 most recently trained.").font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

// MARK: Lifts

private struct LiftsSection: View {
    let workouts: [Workout]
    @State private var selected: UUID?

    private var options: [(id: UUID, name: String)] { ProgressData.trainedExercises(in: workouts) }
    private var current: UUID? { selected ?? options.first?.id }

    var body: some View {
        VStack(spacing: Spacing.m) {
            if options.isEmpty {
                Text("Log some weighted sets and each lift gets its own chart here.")
                    .font(AppFont.body).foregroundStyle(AppColor.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading).card()
            } else if let id = current {
                picker(id)
                chartCard(id)
            }
        }
    }

    private func picker(_ id: UUID) -> some View {
        Menu {
            ForEach(options, id: \.id) { o in Button(o.name) { selected = o.id } }
        } label: {
            HStack {
                Text(options.first { $0.id == id }?.name ?? "Exercise").foregroundStyle(AppColor.textPrimary)
                Spacer()
                Image(systemName: "chevron.up.chevron.down").foregroundStyle(AppColor.textSecondary)
            }
            .card()
        }
    }

    private func chartCard(_ id: UUID) -> some View {
        let sessions = ProgressData.sessions(for: id, in: workouts)
        let series = ProgressMath.oneRepMaxSeries(sessions)
        let recs = RecordsCalculator.records(from: sessions)
        return VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Estimated one-rep max").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
            if series.count >= 2 {
                Chart(series, id: \.date) { p in
                    LineMark(x: .value("Date", p.date), y: .value("kg", p.value)).foregroundStyle(AppColor.accentPrimary)
                    PointMark(x: .value("Date", p.date), y: .value("kg", p.value)).foregroundStyle(AppColor.accentPrimary)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 180)
            } else {
                Text("Train this lift at least twice to see a trend.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            }
            HStack {
                stat("Heaviest", recs.heaviestWeight.map { "\(formatWeight($0)) kg" } ?? "–")
                stat("Best 1RM", recs.bestEstimatedOneRepMax.map { "\(formatWeight($0)) kg" } ?? "–")
                stat("Best set", recs.bestSetVolume.map { "\(formatWeight($0)) kg" } ?? "–")
            }
            Text("Estimated with the Epley formula from working sets only (warm-ups are ignored).")
                .font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func stat(_ t: String, _ v: String) -> some View {
        VStack(spacing: 2) {
            Text(t).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            Text(v).font(AppFont.number(16)).foregroundStyle(AppColor.textPrimary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: Body

private struct BodySection: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WeightEntry.date) private var weights: [WeightEntry]
    @Query(sort: \MealEntry.date) private var meals: [MealEntry]
    @Query private var targets: [DailyNutritionTarget]
    @Query(sort: \BodyMeasurement.date) private var measurements: [BodyMeasurement]
    @State private var showAdd = false
    @State private var chartKind: String?

    private var kinds: [String] { Array(Set(measurements.map(\.kind))).sorted() }

    var body: some View {
        VStack(spacing: Spacing.m) {
            weightCard
            caloriesCard
            measurementsCard
        }
        .sheet(isPresented: $showAdd) { AddMeasurementSheet() }
    }

    private var weightCard: some View {
        let points = weights.map { WeightPoint(date: $0.date, kg: $0.kg) }
        let avg = BodyMetrics.sevenDayAverage(points, now: .now)
        return VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text("Body weight").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                Spacer()
                if let avg { Text(String(format: "7-day avg %.1f kg", avg)).font(AppFont.caption).foregroundStyle(AppColor.textSecondary) }
            }
            if weights.count >= 2 {
                Chart(weights, id: \.id) { e in
                    LineMark(x: .value("Date", e.date), y: .value("kg", e.kg)).foregroundStyle(AppColor.accentSecondary)
                    PointMark(x: .value("Date", e.date), y: .value("kg", e.kg)).foregroundStyle(AppColor.accentSecondary)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 160)
            } else {
                Text("Add at least two weigh-ins on the Home tab to see a trend.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var caloriesCard: some View {
        let entries = meals.map { DatedValue(date: $0.date, value: $0.kcal) }
        let days = ProgressMath.dailyTotals(entries, days: 14, now: .now, calendar: .current)
        let target = ProfileService.currentTarget(targets, on: .now)?.kcal
        return VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Calories, last 14 days").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
            if meals.isEmpty {
                Text("Log meals to see your calories here.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            } else {
                Chart {
                    ForEach(days, id: \.date) { d in
                        BarMark(x: .value("Day", d.date, unit: .day), y: .value("kcal", d.value))
                            .foregroundStyle(AppColor.accentEnergy)
                    }
                    if let target {
                        RuleMark(y: .value("Target", target))
                            .foregroundStyle(AppColor.textSecondary)
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    }
                }
                .frame(height: 160)
                if target != nil {
                    Text("Dashed line is your daily target.").font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var measurementsCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text("Measurements").font(AppFont.heading).foregroundStyle(AppColor.textPrimary)
                Spacer()
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill").font(.system(size: 24)).foregroundStyle(AppColor.accentPrimary)
                }
                .accessibilityLabel("Add measurement")
            }
            if kinds.isEmpty {
                Text("Track waist, chest, arms and more. Tap + to add the first one.").font(AppFont.body).foregroundStyle(AppColor.textSecondary)
            }
            ForEach(kinds, id: \.self) { kind in
                kindRow(kind)
            }
            if let k = chartKind ?? kinds.first, points(k).count >= 2 {
                Chart(points(k), id: \.date) { p in
                    LineMark(x: .value("Date", p.date), y: .value("cm", p.value)).foregroundStyle(AppColor.accentFat)
                    PointMark(x: .value("Date", p.date), y: .value("cm", p.value)).foregroundStyle(AppColor.accentFat)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .frame(height: 140)
                Text("Chart: \(k)").font(AppFont.caption).foregroundStyle(AppColor.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func points(_ kind: String) -> [DatedValue] {
        measurements.filter { $0.kind == kind }.map { DatedValue(date: $0.date, value: $0.cm) }
    }

    private func kindRow(_ kind: String) -> some View {
        let change = ProgressMath.measurementChange(points(kind))
        return Button { chartKind = kind } label: {
            HStack {
                Text(kind.capitalized).foregroundStyle(AppColor.textPrimary)
                Spacer()
                if let change {
                    Text(String(format: "%.1f cm", change.latest)).font(AppFont.number(16)).foregroundStyle(AppColor.textPrimary)
                    if let d = change.delta {
                        Text(String(format: "%+.1f", d)).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                    }
                }
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .swipeToDelete { deleteLatest(kind) }
    }

    /// Removes the most recent entry of this kind (handy for fixing a typo).
    private func deleteLatest(_ kind: String) {
        if let last = measurements.last(where: { $0.kind == kind }) {
            context.delete(last)
            try? context.save()
        }
    }
}

private struct AddMeasurementSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var existing: [BodyMeasurement]
    @State private var kind = "Waist"
    @State private var custom = ""
    @State private var cm = ""
    @State private var date = Date()
    @State private var error: String?

    private static let common = ["Waist", "Chest", "Hips", "Neck", "Shoulders", "Left arm", "Right arm", "Left thigh", "Right thigh", "Calves"]
    private var choices: [String] {
        Self.common + Array(Set(existing.map { $0.kind.capitalized })).filter { !Self.common.contains($0) }.sorted() + ["Other…"]
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Part", selection: $kind) { ForEach(choices, id: \.self) { Text($0).tag($0) } }
                if kind == "Other…" { TextField("Name", text: $custom) }
                TextField("Size in cm", text: $cm).keyboardType(.decimalPad)
                DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                if let error { Text(error).foregroundStyle(AppColor.danger) }
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle("New measurement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
        }
    }

    private func save() {
        let name = (kind == "Other…" ? custom : kind).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !name.isEmpty, name.count <= 30 else { error = "Enter a name up to 30 characters."; return }
        guard let v = Double(cm.replacingOccurrences(of: ",", with: ".")), (1...300).contains(v) else {
            error = "Enter a size between 1 and 300 cm."; return
        }
        context.insert(BodyMeasurement(date: date, kind: name, cm: v))
        try? context.save()
        dismiss()
    }
}
