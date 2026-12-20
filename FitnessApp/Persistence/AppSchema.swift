import Foundation
import SwiftData

enum AppSchema {
    static let models: [any PersistentModel.Type] = [
        UserProfile.self, WeightEntry.self, BodyMeasurement.self, AppSettings.self,
        Exercise.self,
        WorkoutRoutine.self, RoutineExercise.self, RoutineSet.self,
        Workout.self, WorkoutExercise.self, WorkoutSet.self,
        FoodItem.self, MealEntry.self, DailyNutritionTarget.self
    ]

    static func makeContainer(inMemory: Bool = false, url: URL? = nil) throws -> ModelContainer {
        let schema = Schema(models)
        let config: ModelConfiguration
        if let url {
            config = ModelConfiguration(schema: schema, url: url)
        } else {
            config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        }
        return try ModelContainer(for: schema, configurations: [config])
    }
}
