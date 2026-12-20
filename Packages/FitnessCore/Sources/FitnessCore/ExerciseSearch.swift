import Foundation

public enum ExerciseSearch {
    /// Case-insensitive match on name, equipment and muscle names. `muscle` and `equipment`
    /// filters match primary muscles (and secondary when `includeSecondary` is set).
    public static func matches(name: String, primary: [MuscleGroup], secondary: [MuscleGroup], equipment: String,
                               query: String, muscle: MuscleGroup?, equipmentFilter: String?,
                               includeSecondary: Bool = false) -> Bool {
        if let muscle {
            let hit = primary.contains(muscle) || (includeSecondary && secondary.contains(muscle))
            if !hit { return false }
        }
        if let equipmentFilter, equipment.caseInsensitiveCompare(equipmentFilter) != .orderedSame { return false }
        let terms = query.lowercased().split(whereSeparator: \.isWhitespace)
        if terms.isEmpty { return true }
        let haystack = ([name, equipment] + primary.map(\.displayName) + secondary.map(\.displayName)).joined(separator: " ").lowercased()
        return terms.allSatisfy { haystack.contains($0) }
    }

    /// Accepts only http(s) links; adds https:// when the scheme is missing.
    public static func videoURL(_ text: String) -> URL? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !t.contains(" ") else { return nil }
        let candidate = t.contains("://") ? t : "https://" + t
        guard let url = URL(string: candidate), let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https", let host = url.host, host.contains(".") else { return nil }
        return url
    }

    /// Returns a problem description, or nil when the name is acceptable.
    public static func nameProblem(_ name: String, existing: [String], editing original: String? = nil) -> String? {
        let t = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return "Enter a name." }
        let clash = existing.contains { $0.caseInsensitiveCompare(t) == .orderedSame && $0 != original }
        return clash ? "An exercise with this name already exists." : nil
    }
}
