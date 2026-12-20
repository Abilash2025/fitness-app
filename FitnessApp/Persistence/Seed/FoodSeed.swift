import FitnessCore

/// Starter foods, per 100 g (or 100 ml). Values are typical averages and can be edited in the app.
struct SeedFood {
    let name: String
    let kcal: Double, protein: Double, carbs: Double, fat: Double
    var unit: FoodUnit = .gram
    var gramsPerPiece: Double? = nil
    var gramsPerServing: Double? = nil
}

enum FoodSeed {
    static let all: [SeedFood] = [
        .init(name: "Chicken breast, cooked", kcal: 165, protein: 31, carbs: 0, fat: 3.6),
        .init(name: "Chicken thigh, cooked", kcal: 209, protein: 26, carbs: 0, fat: 10.9),
        .init(name: "Egg, whole", kcal: 143, protein: 12.6, carbs: 0.7, fat: 9.5, gramsPerPiece: 50),
        .init(name: "Egg white", kcal: 52, protein: 10.9, carbs: 0.7, fat: 0.2, gramsPerPiece: 33),
        .init(name: "Salmon, cooked", kcal: 206, protein: 22, carbs: 0, fat: 12),
        .init(name: "Tuna, canned in water", kcal: 116, protein: 25.5, carbs: 0, fat: 0.8),
        .init(name: "Lean beef mince, cooked", kcal: 217, protein: 26, carbs: 0, fat: 12),
        .init(name: "Mutton, cooked", kcal: 258, protein: 25, carbs: 0, fat: 17),
        .init(name: "Prawns, cooked", kcal: 99, protein: 24, carbs: 0.2, fat: 0.3),
        .init(name: "Paneer", kcal: 296, protein: 18, carbs: 3.6, fat: 23),
        .init(name: "Tofu, firm", kcal: 144, protein: 15.8, carbs: 2.8, fat: 8.7),
        .init(name: "Whey protein powder", kcal: 400, protein: 80, carbs: 8, fat: 6, gramsPerServing: 30),
        .init(name: "Milk, whole", kcal: 61, protein: 3.2, carbs: 4.8, fat: 3.3, unit: .millilitre),
        .init(name: "Milk, skimmed", kcal: 34, protein: 3.4, carbs: 5, fat: 0.1, unit: .millilitre),
        .init(name: "Curd / plain yogurt", kcal: 61, protein: 3.5, carbs: 4.7, fat: 3.3),
        .init(name: "Greek yogurt, non-fat", kcal: 59, protein: 10, carbs: 3.6, fat: 0.4),
        .init(name: "Cheddar cheese", kcal: 403, protein: 25, carbs: 1.3, fat: 33),
        .init(name: "Butter", kcal: 717, protein: 0.9, carbs: 0.1, fat: 81),
        .init(name: "Ghee", kcal: 900, protein: 0, carbs: 0, fat: 100),
        .init(name: "Olive oil", kcal: 884, protein: 0, carbs: 0, fat: 100, unit: .millilitre),
        .init(name: "White rice, cooked", kcal: 130, protein: 2.7, carbs: 28, fat: 0.3),
        .init(name: "Brown rice, cooked", kcal: 112, protein: 2.3, carbs: 23.5, fat: 0.8),
        .init(name: "Rolled oats, dry", kcal: 379, protein: 13.2, carbs: 67.7, fat: 6.5),
        .init(name: "Chapati / roti", kcal: 297, protein: 9.8, carbs: 46, fat: 7.5, gramsPerPiece: 40),
        .init(name: "Whole wheat bread", kcal: 247, protein: 13, carbs: 41, fat: 3.4, gramsPerPiece: 30),
        .init(name: "White bread", kcal: 265, protein: 9, carbs: 49, fat: 3.2, gramsPerPiece: 28),
        .init(name: "Pasta, cooked", kcal: 158, protein: 5.8, carbs: 31, fat: 0.9),
        .init(name: "Idli", kcal: 130, protein: 3.9, carbs: 27, fat: 0.4, gramsPerPiece: 40),
        .init(name: "Dosa, plain", kcal: 168, protein: 3.9, carbs: 29, fat: 3.7, gramsPerPiece: 90),
        .init(name: "Potato, boiled", kcal: 87, protein: 1.9, carbs: 20, fat: 0.1),
        .init(name: "Sweet potato, boiled", kcal: 76, protein: 1.4, carbs: 18, fat: 0.1),
        .init(name: "Lentils (dal), cooked", kcal: 116, protein: 9, carbs: 20, fat: 0.4),
        .init(name: "Chickpeas, cooked", kcal: 164, protein: 8.9, carbs: 27, fat: 2.6),
        .init(name: "Rajma (kidney beans), cooked", kcal: 127, protein: 8.7, carbs: 22.8, fat: 0.5),
        .init(name: "Banana", kcal: 89, protein: 1.1, carbs: 23, fat: 0.3, gramsPerPiece: 118),
        .init(name: "Apple", kcal: 52, protein: 0.3, carbs: 14, fat: 0.2, gramsPerPiece: 182),
        .init(name: "Orange", kcal: 47, protein: 0.9, carbs: 12, fat: 0.1, gramsPerPiece: 130),
        .init(name: "Mango", kcal: 60, protein: 0.8, carbs: 15, fat: 0.4),
        .init(name: "Grapes", kcal: 69, protein: 0.7, carbs: 18, fat: 0.2),
        .init(name: "Papaya", kcal: 43, protein: 0.5, carbs: 11, fat: 0.3),
        .init(name: "Watermelon", kcal: 30, protein: 0.6, carbs: 7.6, fat: 0.2),
        .init(name: "Broccoli", kcal: 34, protein: 2.8, carbs: 7, fat: 0.4),
        .init(name: "Spinach", kcal: 23, protein: 2.9, carbs: 3.6, fat: 0.4),
        .init(name: "Carrot", kcal: 41, protein: 0.9, carbs: 10, fat: 0.2),
        .init(name: "Tomato", kcal: 18, protein: 0.9, carbs: 3.9, fat: 0.2, gramsPerPiece: 123),
        .init(name: "Cucumber", kcal: 15, protein: 0.7, carbs: 3.6, fat: 0.1),
        .init(name: "Onion", kcal: 40, protein: 1.1, carbs: 9.3, fat: 0.1, gramsPerPiece: 110),
        .init(name: "Cauliflower", kcal: 25, protein: 1.9, carbs: 5, fat: 0.3),
        .init(name: "Almonds", kcal: 579, protein: 21, carbs: 22, fat: 50),
        .init(name: "Peanuts", kcal: 567, protein: 26, carbs: 16, fat: 49),
        .init(name: "Peanut butter", kcal: 588, protein: 25, carbs: 20, fat: 50),
        .init(name: "Cashews", kcal: 553, protein: 18, carbs: 30, fat: 44),
        .init(name: "Walnuts", kcal: 654, protein: 15, carbs: 14, fat: 65),
        .init(name: "Dark chocolate (70%)", kcal: 598, protein: 7.8, carbs: 46, fat: 43),
        .init(name: "Honey", kcal: 304, protein: 0.3, carbs: 82, fat: 0),
        .init(name: "Sugar", kcal: 387, protein: 0, carbs: 100, fat: 0),
        .init(name: "Orange juice", kcal: 45, protein: 0.7, carbs: 10.4, fat: 0.2, unit: .millilitre),
        .init(name: "Coconut water", kcal: 19, protein: 0.7, carbs: 3.7, fat: 0.2, unit: .millilitre),
        .init(name: "Biscuit (digestive)", kcal: 480, protein: 7, carbs: 65, fat: 21, gramsPerPiece: 15),
        .init(name: "Potato chips", kcal: 536, protein: 7, carbs: 53, fat: 34),
        .init(name: "Samosa", kcal: 262, protein: 4.6, carbs: 24, fat: 17, gramsPerPiece: 60),
        .init(name: "Chicken biryani", kcal: 160, protein: 8, carbs: 20, fat: 5)
    ]
}
