import Foundation

/// Port of the web game's run and scoring logic (index.html: working(), why(), run()).
/// Keep behaviour identical; the tests replay the same cases.
struct StepOutcome: Hashable {
    var step: Mission.Step
    /// Library that did the step, nil if the step failed.
    var library: String?
    /// Short tip when the step failed.
    var tip: String?
    var passed: Bool { library != nil }
}

struct RunResult {
    var steps: [StepOutcome]          // up to and including the failed step
    var failedStep: Mission.Step?
    var used: [String]                // libraries that took part, in order
    var gym: String?                  // simulator used for practice
    var notes: [String]               // one line per extra library
    var score: Int                    // 0 on fail
    var stars: Int                    // 0 on fail
    var passed: Bool { failedStep == nil }
}

struct Engine {
    let data: GameData

    private func lib(_ k: String) -> Library { data.library(k)! }
    private func gpuBlocked(_ l: Library, _ m: Mission) -> Bool { l.gpu == 1 && !m.gpu }

    /// Libraries that can actually work on this robot (build order kept).
    func working(_ build: [String], _ m: Mission) -> [String] {
        var w = build.filter { !gpuBlocked(lib($0), m) }
        var changed = true
        while changed {
            changed = false
            for k in w where w.contains(k) {
                let unmet = lib(k).needs.contains { c in !w.contains { j in j != k && lib(j).provides.contains(c) } }
                if unmet { w.removeAll { $0 == k }; changed = true }
            }
        }
        return w
    }

    /// Why a capability has no working provider, as a short tip.
    func why(_ m: Mission, _ cap: String, build: [String], working w: [String]) -> String {
        let cands = build.filter { lib($0).provides.contains(cap) }
        func options(_ c: String, _ n: Int) -> String {
            data.libraries.filter { $0.provides.contains(c) && !gpuBlocked($0, m) }.prefix(n).map(\.name).joined(separator: " or ")
        }
        guard let k = cands.first else {
            return "Nothing plugged in can do this. Try \(options(cap, 3))."
        }
        let l = lib(k)
        if gpuBlocked(l, m) { return "\(l.name) needs an NVIDIA GPU, and this robot has none." }
        let miss = l.needs.filter { c in !w.contains { lib($0).provides.contains(c) } }
        let fix = miss.map { options($0, 2) }.joined(separator: ", plus ")
        return "\(l.name) is plugged in but can't run yet: it needs \(fix)."
    }

    /// The capability a player should add next to fix a failed step (the step's own, or a missing need of
    /// the library that couldn't run). Used to open the right toolbox shelf; mirrors why().
    func fixCapability(_ m: Mission, _ cap: String, build: [String]) -> String {
        let w = working(build, m)
        guard let k = build.first(where: { lib($0).provides.contains(cap) }), !gpuBlocked(lib(k), m) else { return cap }
        return lib(k).needs.first { c in !w.contains { lib($0).provides.contains(c) } } ?? cap
    }

    /// First library on the shelf (that can run on this robot) offering a capability.
    func firstProvider(_ cap: String, _ m: Mission) -> Library? {
        data.libraries.first { $0.provides.contains(cap) && !gpuBlocked($0, m) }
    }

    func run(_ build: [String], _ m: Mission) -> RunResult {
        let w = working(build, m)
        var used: [String] = []
        func add(_ k: String) {
            if used.contains(k) { return }
            used.append(k)
            for c in lib(k).needs {
                if let j = w.first(where: { $0 != k && lib($0).provides.contains(c) }) { add(j) }
            }
        }
        var outcomes: [StepOutcome] = []
        var failed: Mission.Step?
        for step in m.steps {
            if let k = w.first(where: { lib($0).provides.contains(step.capability) }) {
                add(k)
                outcomes.append(StepOutcome(step: step, library: k, tip: nil))
            } else {
                outcomes.append(StepOutcome(step: step, library: nil, tip: why(m, step.capability, build: build, working: w)))
                failed = step
                break
            }
        }
        let gym = build.first { lib($0).category == "sim" && w.contains($0) }
        if let gym, !used.contains(gym) { used.append(gym) }
        let extra = build.filter { !used.contains($0) }
        let eigenUsedBy = used.filter { data.eigenUsers.contains($0) }
        let notes: [String] = extra.map { k in
            let l = lib(k)
            if k == "eigen" && !eigenUsedBy.isEmpty {
                return "Eigen: already pulled in by \(eigenUsedBy.prefix(2).map { lib($0).name }.joined(separator: " and ")). No need to add it yourself."
            }
            if gpuBlocked(l, m) { return "\(l.name): needs an NVIDIA GPU, so it sits idle on this robot." }
            if l.category == "sim" { return "\(l.name): one practice gym is enough for this score." }
            return "\(l.name): not needed for this mission."
        }
        var score = 0, stars = 0
        if failed == nil {
            score = max(60, 80 + (gym != nil ? 20 : 0) - 6 * extra.count)
            stars = score >= 95 ? 3 : score >= 80 ? 2 : 1
        }
        return RunResult(steps: outcomes, failedStep: failed, used: used, gym: gym, notes: notes, score: score, stars: stars)
    }

    /// Finds some passing build that obeys `allowed`, or nil. Used to prove daily challenges are solvable.
    func solve(_ m: Mission, allowed: (Library) -> Bool, maxSize: Int = 12) -> [String]? {
        let pool = data.libraries.filter { allowed($0) && !gpuBlocked($0, m) && $0.category != "sim" }.map(\.id)
        func search(_ build: [String]) -> [String]? {
            let r = run(build, m)
            if r.passed { return build }
            if build.count >= maxSize { return nil }
            // the capability that is missing: the failed step's, or an unmet need of a plugged-in library
            let w = working(build, m)
            var missing: [String] = []
            if let f = r.failedStep, !w.contains(where: { lib($0).provides.contains(f.capability) }) {
                let stuck = build.filter { lib($0).provides.contains(f.capability) && !w.contains($0) }
                if let s = stuck.first {
                    missing = lib(s).needs.filter { c in !w.contains { lib($0).provides.contains(c) } }
                } else { missing = [f.capability] }
            }
            guard let cap = missing.first else { return nil }
            for k in pool where !build.contains(k) && lib(k).provides.contains(cap) {
                if let found = search(build + [k]) { return found }
            }
            return nil
        }
        return search([])
    }
}
