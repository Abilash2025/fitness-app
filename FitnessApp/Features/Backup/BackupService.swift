import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Everything the app stores, as plain values. The USDA key is not included (it lives only on the phone).
struct BackupFile: Codable {
    static let formatName = "fitness-app-backup"
    static let currentVersion = 1

    var format = BackupFile.formatName
    var version = BackupFile.currentVersion
    var exportedAt = Date()
    var profile: ProfileDTO?
    var settings: SettingsDTO?
    var weights: [WeightDTO] = []
    var measurements: [MeasurementDTO] = []
    var exercises: [ExerciseDTO] = []
    var routines: [RoutineDTO] = []
    var workouts: [WorkoutDTO] = []
    var foods: [FoodDTO] = []
    var meals: [MealDTO] = []
    var targets: [TargetDTO] = []

    struct ProfileDTO: Codable { var name: String; var age: Int; var heightCm: Double; var createdAt: Date }
    struct SettingsDTO: Codable {
        var recommendationsEnabled: Bool, warmupSuggestionsEnabled: Bool
        var repMin: Int, repMax: Int
        var upperBodyIncrementKg: Double, lowerBodyIncrementKg: Double, barWeightKg: Double
        var restSeconds: Int
    }
    struct WeightDTO: Codable { var id: UUID; var date: Date; var kg: Double; var note: String }
    struct MeasurementDTO: Codable { var id: UUID; var date: Date; var kind: String; var cm: Double }
    struct ExerciseDTO: Codable {
        var id: UUID; var name: String
        var primary: [String]; var secondary: [String]
        var equipment: String; var videoURL: String; var notes: String
        var isCustom: Bool; var isLowerBody: Bool
    }
    struct RoutineDTO: Codable {
        var id: UUID; var name: String; var notes: String; var createdAt: Date
        var exercises: [RoutineExerciseDTO]
    }
    struct RoutineExerciseDTO: Codable {
        var order: Int; var exerciseID: UUID; var exerciseName: String; var notes: String
        var sets: [RoutineSetDTO]
    }
    struct RoutineSetDTO: Codable { var order: Int; var type: String; var targetReps: Int? }
    struct WorkoutDTO: Codable {
        var id: UUID; var name: String; var routineID: UUID?
        var startedAt: Date; var endedAt: Date?; var pausedAt: Date?; var pausedTotal: Double
        var status: String; var notes: String
        var exercises: [WorkoutExerciseDTO]
    }
    struct WorkoutExerciseDTO: Codable {
        var order: Int; var exerciseID: UUID; var exerciseName: String; var notes: String
        var sets: [WorkoutSetDTO]
    }
    struct WorkoutSetDTO: Codable {
        var order: Int; var type: String
        var targetWeight: Double?; var targetReps: Int?
        var previousWeight: Double?; var previousReps: Int?
        var weight: Double?; var reps: Int?
        var isCompleted: Bool; var completedAt: Date?
    }
    struct FoodDTO: Codable {
        var id: UUID; var name: String; var brand: String
        var baseQuantity: Double; var baseUnit: String
        var kcal: Double; var protein: Double; var carbs: Double; var fat: Double
        var defaultQuantity: Double; var defaultUnit: String
        var gramsPerPiece: Double?; var gramsPerServing: Double?
        var isFavorite: Bool; var lastUsedAt: Date?; var source: String
    }
    struct MealDTO: Codable {
        var id: UUID; var date: Date; var mealType: String
        var foodID: UUID?; var foodName: String
        var quantity: Double; var unit: String
        var kcal: Double; var protein: Double; var carbs: Double; var fat: Double
    }
    struct TargetDTO: Codable {
        var effectiveFrom: Date; var kcal: Double; var protein: Double; var carbs: Double; var fat: Double
    }
}

enum BackupError: LocalizedError {
    case notABackup, newerVersion(Int), unreadable

    var errorDescription: String? {
        switch self {
        case .notABackup: return "This file isn't a backup from this app."
        case .newerVersion(let v): return "This backup was made by a newer version of the app (format \(v)). Update the app first."
        case .unreadable: return "The backup file is damaged or incomplete, so nothing was changed."
        }
    }
}

enum BackupService {
    static func fileName(now: Date = .now) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return "fitness-backup-\(f.string(from: now))"
    }

    // MARK: Export

    static func snapshot(_ context: ModelContext) throws -> BackupFile {
        var b = BackupFile()
        if let p = try context.fetch(FetchDescriptor<UserProfile>()).first {
            b.profile = .init(name: p.name, age: p.age, heightCm: p.heightCm, createdAt: p.createdAt)
        }
        if let s = try context.fetch(FetchDescriptor<AppSettings>()).first {
            b.settings = .init(recommendationsEnabled: s.recommendationsEnabled, warmupSuggestionsEnabled: s.warmupSuggestionsEnabled,
                               repMin: s.repMin, repMax: s.repMax, upperBodyIncrementKg: s.upperBodyIncrementKg,
                               lowerBodyIncrementKg: s.lowerBodyIncrementKg, barWeightKg: s.barWeightKg, restSeconds: s.restSeconds)
        }
        b.weights = try context.fetch(FetchDescriptor<WeightEntry>(sortBy: [SortDescriptor(\.date)]))
            .map { .init(id: $0.id, date: $0.date, kg: $0.kg, note: $0.note) }
        b.measurements = try context.fetch(FetchDescriptor<BodyMeasurement>(sortBy: [SortDescriptor(\.date)]))
            .map { .init(id: $0.id, date: $0.date, kind: $0.kind, cm: $0.cm) }
        b.exercises = try context.fetch(FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\.name)])).map {
            .init(id: $0.id, name: $0.name, primary: $0.primaryMusclesRaw, secondary: $0.secondaryMusclesRaw,
                  equipment: $0.equipment, videoURL: $0.videoURL, notes: $0.notes,
                  isCustom: $0.isCustom, isLowerBody: $0.isLowerBody)
        }
        b.routines = try context.fetch(FetchDescriptor<WorkoutRoutine>(sortBy: [SortDescriptor(\.createdAt)])).map { r in
            .init(id: r.id, name: r.name, notes: r.notes, createdAt: r.createdAt,
                  exercises: r.sortedExercises.map { e in
                      .init(order: e.order, exerciseID: e.exerciseID, exerciseName: e.exerciseName, notes: e.notes,
                            sets: e.sortedSets.map { .init(order: $0.order, type: $0.typeRaw, targetReps: $0.targetReps) })
                  })
        }
        b.workouts = try context.fetch(FetchDescriptor<Workout>(sortBy: [SortDescriptor(\.startedAt)])).map { w in
            .init(id: w.id, name: w.name, routineID: w.routineID, startedAt: w.startedAt, endedAt: w.endedAt,
                  pausedAt: w.pausedAt, pausedTotal: w.pausedTotal, status: w.statusRaw, notes: w.notes,
                  exercises: w.sortedExercises.map { e in
                      .init(order: e.order, exerciseID: e.exerciseID, exerciseName: e.exerciseName, notes: e.notes,
                            sets: e.sortedSets.map { s in
                                .init(order: s.order, type: s.typeRaw, targetWeight: s.targetWeight, targetReps: s.targetReps,
                                      previousWeight: s.previousWeight, previousReps: s.previousReps,
                                      weight: s.weight, reps: s.reps, isCompleted: s.isCompleted, completedAt: s.completedAt)
                            })
                  })
        }
        b.foods = try context.fetch(FetchDescriptor<FoodItem>(sortBy: [SortDescriptor(\.name)])).map {
            .init(id: $0.id, name: $0.name, brand: $0.brand, baseQuantity: $0.baseQuantity, baseUnit: $0.baseUnitRaw,
                  kcal: $0.kcal, protein: $0.protein, carbs: $0.carbs, fat: $0.fat,
                  defaultQuantity: $0.defaultQuantity, defaultUnit: $0.defaultUnitRaw,
                  gramsPerPiece: $0.gramsPerPiece, gramsPerServing: $0.gramsPerServing,
                  isFavorite: $0.isFavorite, lastUsedAt: $0.lastUsedAt, source: $0.source)
        }
        b.meals = try context.fetch(FetchDescriptor<MealEntry>(sortBy: [SortDescriptor(\.date)])).map {
            .init(id: $0.id, date: $0.date, mealType: $0.mealTypeRaw, foodID: $0.foodID, foodName: $0.foodName,
                  quantity: $0.quantity, unit: $0.unitRaw, kcal: $0.kcal, protein: $0.protein, carbs: $0.carbs, fat: $0.fat)
        }
        b.targets = try context.fetch(FetchDescriptor<DailyNutritionTarget>(sortBy: [SortDescriptor(\.effectiveFrom)])).map {
            .init(effectiveFrom: $0.effectiveFrom, kcal: $0.kcal, protein: $0.protein, carbs: $0.carbs, fat: $0.fat)
        }
        return b
    }

    static func export(_ context: ModelContext) throws -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try enc.encode(try snapshot(context))
    }

    // MARK: Restore

    /// Reads and checks a backup without touching any data.
    static func decode(_ data: Data) throws -> BackupFile {
        struct Header: Decodable { var format: String?; var version: Int? }
        guard let head = try? JSONDecoder().decode(Header.self, from: data), head.format == BackupFile.formatName else {
            throw BackupError.notABackup
        }
        if let v = head.version, v > BackupFile.currentVersion { throw BackupError.newerVersion(v) }
        guard let file = try? JSONDecoder().decode(BackupFile.self, from: data) else { throw BackupError.unreadable }
        return file
    }

    /// Replaces everything in the app with the backup. The file is fully read and checked first,
    /// so a bad file never wipes your data.
    static func restore(_ data: Data, into context: ModelContext) throws {
        let b = try decode(data)
        try wipe(context)

        if let p = b.profile {
            let u = UserProfile(name: p.name, age: p.age, heightCm: p.heightCm, createdAt: p.createdAt)
            context.insert(u)
        }
        let s = AppSettings()
        if let d = b.settings {
            s.recommendationsEnabled = d.recommendationsEnabled; s.warmupSuggestionsEnabled = d.warmupSuggestionsEnabled
            s.repMin = d.repMin; s.repMax = d.repMax
            s.upperBodyIncrementKg = d.upperBodyIncrementKg; s.lowerBodyIncrementKg = d.lowerBodyIncrementKg
            s.barWeightKg = d.barWeightKg; s.restSeconds = d.restSeconds
        }
        // The backup holds the exercise library, so the starter exercises must not be added again.
        s.didSeed = true
        context.insert(s)

        for d in b.weights { let e = WeightEntry(date: d.date, kg: d.kg, note: d.note); e.id = d.id; context.insert(e) }
        for d in b.measurements { let e = BodyMeasurement(date: d.date, kind: d.kind, cm: d.cm); e.id = d.id; context.insert(e) }
        for d in b.exercises {
            let e = Exercise(name: d.name, primary: [], equipment: d.equipment, videoURL: d.videoURL, notes: d.notes,
                             isCustom: d.isCustom, isLowerBody: d.isLowerBody)
            e.id = d.id; e.primaryMusclesRaw = d.primary; e.secondaryMusclesRaw = d.secondary
            context.insert(e)
        }
        for d in b.routines {
            let r = WorkoutRoutine(name: d.name, notes: d.notes)
            r.id = d.id; r.createdAt = d.createdAt
            context.insert(r)
            for e in d.exercises {
                let re = RoutineExercise(order: e.order, exerciseID: e.exerciseID, exerciseName: e.exerciseName, notes: e.notes)
                context.insert(re)
                r.exercises.append(re)
                for st in e.sets {
                    let rs = RoutineSet(order: st.order, targetReps: st.targetReps)
                    rs.typeRaw = st.type
                    context.insert(rs)
                    re.sets.append(rs)
                }
            }
        }
        for d in b.workouts {
            let w = Workout(name: d.name, routineID: d.routineID, startedAt: d.startedAt)
            w.id = d.id; w.endedAt = d.endedAt; w.pausedAt = d.pausedAt; w.pausedTotal = d.pausedTotal
            w.statusRaw = d.status; w.notes = d.notes
            context.insert(w)
            for e in d.exercises {
                let we = WorkoutExercise(order: e.order, exerciseID: e.exerciseID, exerciseName: e.exerciseName, notes: e.notes)
                context.insert(we)
                w.exercises.append(we)
                for st in e.sets {
                    let ws = WorkoutSet(order: st.order)
                    ws.typeRaw = st.type
                    ws.targetWeight = st.targetWeight; ws.targetReps = st.targetReps
                    ws.previousWeight = st.previousWeight; ws.previousReps = st.previousReps
                    ws.weight = st.weight; ws.reps = st.reps
                    ws.isCompleted = st.isCompleted; ws.completedAt = st.completedAt
                    context.insert(ws)
                    we.sets.append(ws)
                }
            }
        }
        for d in b.foods {
            let f = FoodItem(name: d.name, brand: d.brand, baseQuantity: d.baseQuantity, baseUnit: .gram,
                             kcal: d.kcal, protein: d.protein, carbs: d.carbs, fat: d.fat,
                             gramsPerPiece: d.gramsPerPiece, gramsPerServing: d.gramsPerServing, source: d.source)
            f.id = d.id; f.baseUnitRaw = d.baseUnit
            f.defaultQuantity = d.defaultQuantity; f.defaultUnitRaw = d.defaultUnit
            f.isFavorite = d.isFavorite; f.lastUsedAt = d.lastUsedAt
            context.insert(f)
        }
        for d in b.meals {
            let m = MealEntry(date: d.date, mealType: .snacks, foodID: d.foodID, foodName: d.foodName,
                              quantity: d.quantity, unit: .gram, nutrition: .init(kcal: d.kcal, protein: d.protein, carbs: d.carbs, fat: d.fat))
            m.id = d.id; m.mealTypeRaw = d.mealType; m.unitRaw = d.unit
            context.insert(m)
        }
        for d in b.targets {
            context.insert(DailyNutritionTarget(effectiveFrom: d.effectiveFrom, kcal: d.kcal, protein: d.protein, carbs: d.carbs, fat: d.fat))
        }
        try context.save()
    }

    private static func wipe(_ context: ModelContext) throws {
        try deleteAll(UserProfile.self, context)
        try deleteAll(AppSettings.self, context)
        try deleteAll(WeightEntry.self, context)
        try deleteAll(BodyMeasurement.self, context)
        try deleteAll(Exercise.self, context)
        try deleteAll(WorkoutRoutine.self, context)   // children are deleted with their parent
        try deleteAll(Workout.self, context)
        try deleteAll(FoodItem.self, context)
        try deleteAll(MealEntry.self, context)
        try deleteAll(DailyNutritionTarget.self, context)
        // Save the deletions first so restored rows with the same ids don't collide.
        try context.save()
    }

    private static func deleteAll<T: PersistentModel>(_ type: T.Type, _ context: ModelContext) throws {
        for o in try context.fetch(FetchDescriptor<T>()) { context.delete(o) }
    }
}

/// Wraps backup data so the system file exporter can save it.
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
