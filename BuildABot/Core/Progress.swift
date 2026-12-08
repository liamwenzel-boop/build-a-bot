import Foundation

/// Everything the player has earned. Saved as JSON in UserDefaults.
struct Progress: Codable, Equatable {
    var stars: [String: Int] = [:]          // mission id → best stars
    var discovered: [String] = []           // library ids used in a passing run (codex)
    var runs: Int = 0
    var dailyDone: [String] = []            // "yyyy-MM-dd" days the daily challenge was beaten
    var bestStreak: Int = 0

    var totalStars: Int { stars.values.reduce(0, +) }

    /// Campaign: a mission unlocks once the one before it has at least one star.
    func isUnlocked(_ index: Int, in missions: [Mission]) -> Bool {
        index == 0 || (stars[missions[index - 1].id] ?? 0) > 0
    }

    mutating func record(_ r: RunResult, mission: Mission) -> (newBest: Bool, newLibraries: [String]) {
        runs += 1
        guard r.passed else { return (false, []) }
        var newBest = false
        if r.stars > (stars[mission.id] ?? 0) { stars[mission.id] = r.stars; newBest = true }
        let fresh = r.used.filter { !discovered.contains($0) }
        discovered.append(contentsOf: fresh)
        return (newBest, fresh)
    }

    /// Consecutive days up to today (or yesterday, so the streak survives until you play today).
    func streak(today: Date, calendar: Calendar = .current) -> Int {
        let done = Set(dailyDone)
        var day = today
        if !done.contains(DailyChallenge.key(day, calendar)) {
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        var n = 0
        while done.contains(DailyChallenge.key(day, calendar)) {
            n += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return n
    }

    mutating func markDaily(_ date: Date, calendar: Calendar = .current) {
        let k = DailyChallenge.key(date, calendar)
        if !dailyDone.contains(k) { dailyDone.append(k) }
        bestStreak = max(bestStreak, streak(today: date, calendar: calendar))
    }
}

/// One challenge per day, the same for everyone on that date.
struct DailyChallenge: Equatable {
    enum Rule: String, CaseIterable {
        case lean, cpuOnly, perfect

        var title: String {
            switch self {
            case .lean: return "Lean build"
            case .cpuOnly: return "CPU only"
            case .perfect: return "Perfect run"
            }
        }
    }
    var date: String
    var mission: Mission
    var rule: Rule
    var limit: Int   // max libraries for .lean

    var summary: String {
        switch rule {
        case .lean: return "Pass using \(limit) libraries or fewer."
        case .cpuOnly: return "Pass without any library that needs an NVIDIA GPU."
        case .perfect: return "Pass with 3 stars: a practice gym and nothing extra."
        }
    }

    /// nil = rule met; otherwise why not.
    func check(_ build: [String], _ r: RunResult, data: GameData) -> String? {
        guard r.passed else { return "The mission has to pass first." }
        switch rule {
        case .lean:
            return build.count <= limit ? nil : "You used \(build.count) libraries; the limit is \(limit)."
        case .cpuOnly:
            let gpu = build.compactMap { data.library($0) }.filter { $0.gpu >= 1 }
            return gpu.isEmpty ? nil : "\(gpu.map(\.name).joined(separator: ", ")) leans on a GPU."
        case .perfect:
            return r.stars == 3 ? nil : "That run earned \(r.stars) stars; you need 3."
        }
    }

    static func key(_ date: Date, _ calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    /// Rules each mission can honestly support (CPU only is offered only where a CPU build exists).
    static func rules(for m: Mission, engine: Engine) -> [Rule] {
        var r: [Rule] = [.lean, .perfect]
        if m.gpu, engine.solve(m, allowed: { $0.gpu == 0 }) != nil { r.append(.cpuOnly) }
        return r
    }

    static func lean(_ m: Mission, data: GameData) -> Int {
        m.expertBuild.filter { data.library($0)?.category != "sim" }.count
    }

    static func forDate(_ date: Date, engine: Engine, calendar: Calendar = .current) -> DailyChallenge {
        let k = key(date, calendar)
        // stable hash of the date string (Swift's hashValue is randomised per launch)
        var h: UInt64 = 1469598103934665603
        for b in k.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        let ms = engine.data.missions
        let m = ms[Int(h % UInt64(ms.count))]
        let rules = rules(for: m, engine: engine)
        let rule = rules[Int((h >> 16) % UInt64(rules.count))]
        return DailyChallenge(date: k, mission: m, rule: rule, limit: lean(m, data: engine.data))
    }
}
