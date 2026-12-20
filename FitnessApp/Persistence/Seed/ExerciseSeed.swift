import FitnessCore

struct SeedExercise {
    let name: String
    let primary: [MuscleGroup]
    let secondary: [MuscleGroup]
    let equipment: String
    var lower: Bool = false
}

enum ExerciseSeed {
    static let all: [SeedExercise] = [
        // Chest
        .init(name: "Bench Press", primary: [.chest], secondary: [.triceps, .frontDelts], equipment: "Barbell"),
        .init(name: "Incline Bench Press", primary: [.chest], secondary: [.frontDelts, .triceps], equipment: "Barbell"),
        .init(name: "Dumbbell Bench Press", primary: [.chest], secondary: [.triceps, .frontDelts], equipment: "Dumbbell"),
        .init(name: "Incline Dumbbell Press", primary: [.chest], secondary: [.frontDelts, .triceps], equipment: "Dumbbell"),
        .init(name: "Chest Fly", primary: [.chest], secondary: [.frontDelts], equipment: "Cable"),
        .init(name: "Push-up", primary: [.chest], secondary: [.triceps, .frontDelts], equipment: "Bodyweight"),
        .init(name: "Chest Dip", primary: [.chest], secondary: [.triceps, .frontDelts], equipment: "Bodyweight"),
        // Back
        .init(name: "Lat Pulldown", primary: [.lats], secondary: [.biceps], equipment: "Cable"),
        .init(name: "Pull-up", primary: [.lats], secondary: [.biceps, .midBack], equipment: "Bodyweight"),
        .init(name: "Barbell Row", primary: [.midBack, .lats], secondary: [.biceps, .rearDelts, .lowerBack], equipment: "Barbell"),
        .init(name: "Seated Cable Row", primary: [.midBack, .lats], secondary: [.biceps, .rearDelts], equipment: "Cable"),
        .init(name: "One-Arm Dumbbell Row", primary: [.lats, .midBack], secondary: [.biceps], equipment: "Dumbbell"),
        .init(name: "Face Pull", primary: [.rearDelts], secondary: [.traps, .midBack], equipment: "Cable"),
        .init(name: "Shrug", primary: [.traps], secondary: [.forearms], equipment: "Dumbbell"),
        .init(name: "Back Extension", primary: [.lowerBack], secondary: [.glutes, .hamstrings], equipment: "Bodyweight"),
        // Shoulders
        .init(name: "Overhead Press", primary: [.frontDelts], secondary: [.triceps, .sideDelts], equipment: "Barbell"),
        .init(name: "Dumbbell Shoulder Press", primary: [.frontDelts, .sideDelts], secondary: [.triceps], equipment: "Dumbbell"),
        .init(name: "Lateral Raise", primary: [.sideDelts], secondary: [], equipment: "Dumbbell"),
        .init(name: "Rear Delt Fly", primary: [.rearDelts], secondary: [.midBack], equipment: "Dumbbell"),
        .init(name: "Front Raise", primary: [.frontDelts], secondary: [], equipment: "Dumbbell"),
        // Arms
        .init(name: "Barbell Curl", primary: [.biceps], secondary: [.forearms], equipment: "Barbell"),
        .init(name: "Dumbbell Curl", primary: [.biceps], secondary: [.forearms], equipment: "Dumbbell"),
        .init(name: "Hammer Curl", primary: [.biceps, .forearms], secondary: [], equipment: "Dumbbell"),
        .init(name: "Preacher Curl", primary: [.biceps], secondary: [], equipment: "Machine"),
        .init(name: "Triceps Pushdown", primary: [.triceps], secondary: [], equipment: "Cable"),
        .init(name: "Overhead Triceps Extension", primary: [.triceps], secondary: [], equipment: "Dumbbell"),
        .init(name: "Skull Crusher", primary: [.triceps], secondary: [], equipment: "Barbell"),
        .init(name: "Close-Grip Bench Press", primary: [.triceps], secondary: [.chest, .frontDelts], equipment: "Barbell"),
        .init(name: "Wrist Curl", primary: [.forearms], secondary: [], equipment: "Dumbbell"),
        // Legs
        .init(name: "Squat", primary: [.quads, .glutes], secondary: [.hamstrings, .lowerBack], equipment: "Barbell", lower: true),
        .init(name: "Front Squat", primary: [.quads], secondary: [.glutes, .abs], equipment: "Barbell", lower: true),
        .init(name: "Leg Press", primary: [.quads, .glutes], secondary: [.hamstrings], equipment: "Machine", lower: true),
        .init(name: "Deadlift", primary: [.hamstrings, .glutes, .lowerBack], secondary: [.traps, .forearms, .quads], equipment: "Barbell", lower: true),
        .init(name: "Romanian Deadlift", primary: [.hamstrings, .glutes], secondary: [.lowerBack], equipment: "Barbell", lower: true),
        .init(name: "Lunge", primary: [.quads, .glutes], secondary: [.hamstrings], equipment: "Dumbbell", lower: true),
        .init(name: "Bulgarian Split Squat", primary: [.quads, .glutes], secondary: [.hamstrings], equipment: "Dumbbell", lower: true),
        .init(name: "Leg Extension", primary: [.quads], secondary: [], equipment: "Machine", lower: true),
        .init(name: "Leg Curl", primary: [.hamstrings], secondary: [.calves], equipment: "Machine", lower: true),
        .init(name: "Hip Thrust", primary: [.glutes], secondary: [.hamstrings], equipment: "Barbell", lower: true),
        .init(name: "Standing Calf Raise", primary: [.calves], secondary: [], equipment: "Machine", lower: true),
        .init(name: "Seated Calf Raise", primary: [.calves], secondary: [], equipment: "Machine", lower: true),
        .init(name: "Hip Adduction", primary: [.adductors], secondary: [], equipment: "Machine", lower: true),
        .init(name: "Hip Abduction", primary: [.abductors, .glutes], secondary: [], equipment: "Machine", lower: true),
        // Core
        .init(name: "Plank", primary: [.abs], secondary: [.obliques], equipment: "Bodyweight"),
        .init(name: "Hanging Leg Raise", primary: [.abs], secondary: [.obliques], equipment: "Bodyweight"),
        .init(name: "Cable Crunch", primary: [.abs], secondary: [.obliques], equipment: "Cable"),
        .init(name: "Russian Twist", primary: [.obliques], secondary: [.abs], equipment: "Bodyweight")
    ]
}
