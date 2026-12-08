// Headless tests for the game core. Run: tools/test_core.sh
import Foundation

var failures = 0, checks = 0
func expect(_ ok: Bool, _ msg: @autoclosure () -> String = "", line: Int = #line) {
    checks += 1
    if !ok { failures += 1; print("FAIL line \(line): \(msg())") }
}

let dataURL = URL(fileURLWithPath: CommandLine.arguments[1])
let data = try! GameData.load(from: dataURL)
let engine = Engine(data: data)

// data
expect(data.libraries.count == 40)
expect(data.missions.count == 7)
expect(Set(data.categories.map(\.color)).count == 7)

for m in data.missions {
    // expert build passes with 3 stars
    let r = engine.run(m.expertBuild, m)
    expect(r.passed, "\(m.id) failed at \(r.failedStep?.label ?? "")")
    expect(r.score == 100 && r.stars == 3, "\(m.id): \(r.score) \(r.notes)")
    expect(r.steps.count == m.steps.count)
    // empty build fails at step 1 with a tip
    let e = engine.run([], m)
    expect(!e.passed && e.steps.count == 1 && e.steps[0].tip == "Nothing plugged in can do this. Try ROS 2.", "\(m.id) empty")
    // dropping any non-gym library of the expert build makes it fail (no spare parts in expert builds)
    for k in m.expertBuild where data.library(k)!.category != "sim" {
        let rr = engine.run(m.expertBuild.filter { $0 != k }, m)
        expect(!rr.passed && rr.steps.last?.tip?.isEmpty == false, "\(m.id) still passes without \(k)")
    }
}

// Same cases as the web game, hand-checked against index.html logic.
let mug = data.mission("mug")!, dock = data.mission("dock")!
var r = engine.run(["ros2", "robot_localization", "slam_toolbox", "nav2", "apriltag", "curobo"], dock)
expect(r.failedStep?.capability == "decide")
expect(r.notes.contains("cuRobo V2: needs an NVIDIA GPU, so it sits idle on this robot."), "\(r.notes)")
r = engine.run(["ros2", "robot_localization", "nav2"], dock)
expect(r.failedStep?.capability == "localize")
expect(r.steps.last?.tip == "Nothing plugged in can do this. Try SLAM Toolbox or ORB-SLAM3 or RTAB-Map.", r.steps.last?.tip ?? "")
r = engine.run(["ros2", "robot_localization", "slam_toolbox", "nav2", "foundationpose"], mug)
expect(r.failedStep?.capability == "mask")
r = engine.run(["ros2", "robot_localization", "slam_toolbox", "nav2", "sam", "foundationpose", "moveit2"], mug)
expect(r.failedStep?.capability == "arm")
expect(r.steps.last?.tip == "MoveIt 2 is plugged in but can't run yet: it needs OMPL or Tesseract.", r.steps.last?.tip ?? "")
r = engine.run(["ros2", "robot_localization", "cuvslam"], dock)
expect(r.steps.last?.tip == "cuVSLAM needs an NVIDIA GPU, and this robot has none.", r.steps.last?.tip ?? "")
r = engine.run(dock.expertBuild + ["eigen", "mujoco"], dock)
expect(r.passed && r.score == 88 && r.stars == 2, "\(r.score)")
expect(r.notes.first == "Eigen: already pulled in by robot_localization. No need to add it yourself.", "\(r.notes)")
expect(r.notes.last == "MuJoCo: one practice gym is enough for this score.")
r = engine.run(dock.expertBuild.filter { $0 != "gazebo" }, dock)
expect(r.score == 80 && r.stars == 2)
r = engine.run(dock.expertBuild + ["opencv", "pcl", "ceres", "osqp", "fcl", "kdl", "drake"], dock)
expect(r.score == 60 && r.stars == 1)

// daily challenges: every one in 120 days is solvable
var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "UTC")!
let start = cal.date(from: DateComponents(year: 2026, month: 12, day: 1))!
var seen = Set<String>()
for d in 0..<120 {
    let day = cal.date(byAdding: .day, value: d, to: start)!
    let c = DailyChallenge.forDate(day, engine: engine, calendar: cal)
    seen.insert("\(c.mission.id)/\(c.rule)")
    let build: [String]
    switch c.rule {
    case .lean: build = c.mission.expertBuild.filter { data.library($0)!.category != "sim" }
    case .perfect: build = c.mission.expertBuild
    case .cpuOnly: build = engine.solve(c.mission, allowed: { $0.gpu == 0 })!
    }
    expect(c.check(build, engine.run(build, c.mission), data: data) == nil, "\(c.date) \(c.mission.id) \(c.rule)")
}
expect(seen.count >= 10, "only \(seen.count) daily variants")
print("daily variants in 120 days:", seen.sorted().joined(separator: " "))
for m in data.missions where m.gpu {
    print("CPU-only build for \(m.id):", engine.solve(m, allowed: { $0.gpu == 0 }) ?? ["none"])
}

// campaign and streak
var p = Progress()
expect(p.isUnlocked(0, in: data.missions) && !p.isUnlocked(1, in: data.missions))
let m0 = data.missions[0]
_ = p.record(engine.run([], m0), mission: m0)
expect(!p.isUnlocked(1, in: data.missions))
let res = p.record(engine.run(m0.expertBuild, m0), mission: m0)
expect(res.newBest && p.isUnlocked(1, in: data.missions))
expect(res.newLibraries.count == m0.expertBuild.count)
let d0 = cal.date(from: DateComponents(year: 2026, month: 12, day: 5))!
for i in 0..<3 { p.markDaily(cal.date(byAdding: .day, value: i, to: d0)!, calendar: cal) }
let d3 = cal.date(byAdding: .day, value: 3, to: d0)!
expect(p.streak(today: d3, calendar: cal) == 3)
expect(p.streak(today: cal.date(byAdding: .day, value: 1, to: d3)!, calendar: cal) == 0)
expect(p.bestStreak == 3)

print(failures == 0 ? "ALL PASS (\(checks) checks)" : "\(failures) of \(checks) checks FAILED")
exit(failures == 0 ? 0 : 1)
