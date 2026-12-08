import SwiftUI

@MainActor
final class GameStore: ObservableObject {
    let data: GameData
    let engine: Engine
    @Published var progress: Progress { didSet { save() } }
    @AppStorage("bab.sound") var soundOn = true { didSet { Feedback.shared.soundOn = soundOn } }
    @AppStorage("bab.haptics") var hapticsOn = true { didSet { Feedback.shared.hapticsOn = hapticsOn } }
    @AppStorage("bab.seenHowTo") var seenHowTo = false

    private static let key = "bab.progress"
    /// DEBUG screenshot helper: `-autoplay mug:fail` opens that mission and runs a passing or failing build.
    var autoplay: (mission: String, pass: Bool)? = nil

    init() {
        guard let url = Bundle.main.url(forResource: "game-data", withExtension: "json"),
              let d = try? GameData.load(from: url) else { fatalError("game-data.json missing from the app bundle") }
        data = d
        engine = Engine(data: d)
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-resetProgress") { UserDefaults.standard.removeObject(forKey: Self.key) }
        if let raw = UserDefaults.standard.data(forKey: Self.key), let p = try? JSONDecoder().decode(Progress.self, from: raw) {
            progress = p
        } else {
            progress = Progress()
        }
        #if DEBUG
        // Screenshot helper: -unlockAll gives one star on every mission.
        if args.contains("-unlockAll") { for m in d.missions where progress.stars[m.id] == nil { progress.stars[m.id] = 1 } }
        if let i = args.firstIndex(of: "-autoplay"), i + 1 < args.count {
            let parts = args[i + 1].split(separator: ":").map(String.init)
            if parts.count == 2 { autoplay = (parts[0], parts[1] == "pass") }
        }
        #endif
        Feedback.shared.soundOn = soundOn
        Feedback.shared.hapticsOn = hapticsOn
    }

    private func save() {
        if let raw = try? JSONEncoder().encode(progress) { UserDefaults.standard.set(raw, forKey: Self.key) }
    }

    var today: DailyChallenge { DailyChallenge.forDate(Date(), engine: engine) }
    var dailyDoneToday: Bool { progress.dailyDone.contains(today.date) }
    var streak: Int { progress.streak(today: Date()) }
    var maxStars: Int { data.missions.count * 3 }

    func color(forCategory c: String) -> Color { Color(hex: data.category(c)?.color ?? "#888888") }
    func color(for lib: Library) -> Color { color(forCategory: lib.category) }

    func nextMission(after m: Mission) -> Mission? {
        guard let i = data.missions.firstIndex(of: m), i + 1 < data.missions.count else { return nil }
        return data.missions[i + 1]
    }

    func resetProgress() { progress = Progress(); seenHowTo = false }
}
