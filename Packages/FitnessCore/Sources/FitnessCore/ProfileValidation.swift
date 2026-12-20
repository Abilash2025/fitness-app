import Foundation

public enum ProfileValidation {
    public static let ageRange: ClosedRange<Int> = 10...100
    public static let heightCmRange: ClosedRange<Double> = 100...250
    public static let bodyWeightKgRange: ClosedRange<Double> = 20...500

    /// Parses user-typed decimals, accepting a comma as the decimal separator.
    public static func number(_ text: String) -> Double? {
        let t = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard !t.isEmpty, let v = Double(t), v.isFinite else { return nil }
        return v
    }

    /// Returns a list of human-readable problems; empty means valid.
    public static func validate(name: String, age: String, heightCm: String, weightKg: String?) -> [String] {
        var problems: [String] = []
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { problems.append("Enter your name.") }
        if let a = number(age), a == a.rounded(), ageRange.contains(Int(a)) {} else {
            problems.append("Age must be between \(ageRange.lowerBound) and \(ageRange.upperBound).")
        }
        if let h = number(heightCm), heightCmRange.contains(h) {} else {
            problems.append("Height must be between \(Int(heightCmRange.lowerBound)) and \(Int(heightCmRange.upperBound)) cm.")
        }
        if let w = weightKg {
            if let v = number(w), bodyWeightKgRange.contains(v) {} else {
                problems.append("Weight must be between \(Int(bodyWeightKgRange.lowerBound)) and \(Int(bodyWeightKgRange.upperBound)) kg.")
            }
        }
        return problems
    }
}
