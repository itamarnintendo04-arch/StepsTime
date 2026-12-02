import SwiftUI

enum Mood: Int, CaseIterable {
    case devastated, crying, sad, hopeful, ecstatic

    var title: String {
        switch self {
        case .devastated: "בוכה בהיסטריה"
        case .crying: "בוכה"
        case .sad: "עצוב קצת"
        case .hopeful: "מתחיל לחייך"
        case .ecstatic: "בעננים!"
        }
    }

    var emoji: String {
        switch self {
        case .devastated: "😭"
        case .crying: "😢"
        case .sad: "🥺"
        case .hopeful: "🙂"
        case .ecstatic: "🤩"
        }
    }

    var background: [Color] {
        switch self {
        case .devastated: [Color(red: 0.36, green: 0.41, blue: 0.52), Color(red: 0.58, green: 0.63, blue: 0.72)]
        case .crying: [Color(red: 0.48, green: 0.58, blue: 0.74), Color(red: 0.74, green: 0.8, blue: 0.9)]
        case .sad: [Color(red: 0.62, green: 0.76, blue: 0.92), Color(red: 0.88, green: 0.92, blue: 0.98)]
        case .hopeful: [Color(red: 0.55, green: 0.82, blue: 0.97), Color(red: 1.0, green: 0.95, blue: 0.76)]
        case .ecstatic: [Color(red: 1.0, green: 0.78, blue: 0.38), Color(red: 1.0, green: 0.95, blue: 0.62)]
        }
    }

    var shirt: Color {
        switch self {
        case .devastated: Color(red: 0.45, green: 0.5, blue: 0.6)
        case .crying: Color(red: 0.35, green: 0.5, blue: 0.75)
        case .sad: Color(red: 0.25, green: 0.6, blue: 0.7)
        case .hopeful: Color(red: 0.98, green: 0.6, blue: 0.2)
        case .ecstatic: Color(red: 0.95, green: 0.3, blue: 0.35)
        }
    }
}

enum MoodEngine {
    /// How many steps we "should" have by now: the goal spread over 07:00–22:00.
    static func expectedSteps(goal: Int, at date: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        let hours = Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60
        let fraction = min(max((hours - 7) / 15, 0.12), 1)
        return Int(Double(goal) * fraction)
    }

    static func isInactive(lastHourSteps: Int?, steps: Int, goal: Int, now: Date) -> Bool {
        guard let lastHourSteps, steps < goal else { return false }
        let hour = Calendar.current.component(.hour, from: now)
        return lastHourSteps < 150 && (9..<22).contains(hour)
    }

    /// 0 = totally fine, 1 = sobbing uncontrollably.
    static func sadness(steps: Int, goal: Int, inactive: Bool, now: Date) -> Double {
        guard steps < goal else { return 0 }
        let expected = Double(max(expectedSteps(goal: goal, at: now), 1))
        var s = 1 - Double(steps) / expected
        if inactive { s += 0.2 }
        if Calendar.current.component(.hour, from: now) < 7 { s = min(s, 0.45) } // still early, just sleepy-sad
        return min(max(s, 0), 1)
    }

    static func mood(sadness: Double, steps: Int, goal: Int) -> Mood {
        if steps >= goal { return .ecstatic }
        switch sadness {
        case 0.8...: return .devastated
        case 0.5..<0.8: return .crying
        case 0.2..<0.5: return .sad
        default: return .hopeful
        }
    }

    static func face(steps: Int, goal: Int) -> String {
        let r = Double(steps) / Double(max(goal, 1))
        switch r {
        case 1...: return "😄"
        case 0.6..<1: return "🙂"
        case 0.3..<0.6: return "😢"
        default: return "😭"
        }
    }
}
