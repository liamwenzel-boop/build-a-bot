import SwiftUI

struct MissionView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let mission: Mission
    var daily: DailyChallenge? = nil
    var onNext: (Mission) -> Void = { _ in }

    @State private var build: [String] = []
    @State private var shown: [StepOutcome] = []
    @State private var running = false
    @State private var current: Int? = nil
    @State private var result: RunResult? = nil
    @State private var showResult = false
    @State private var scene = RobotScene()
    @State private var shelf = "nerves"
    @State private var newLibs: [String] = []
    @State private var newBest = false
    @State private var dailyVerdict: String? = nil   // nil = not checked, "" = met
    @State private var expertNote = false
    @State private var info: Library? = nil
    @State private var runTask: Task<Void, Never>? = nil

    var body: some View {
        VStack(spacing: 0) {
        // the robot stays in view while it acts out the run
        RobotView(scene: scene)
            .overlay(alignment: .bottomLeading) {
                Text("\(build.count) plugged in").font(Theme.font(11, .bold)).foregroundStyle(Theme.dim)
                    .padding(.horizontal, 8).padding(.vertical, 4).background(Theme.card, in: Capsule()).padding(8)
            }
            .frame(maxHeight: 210)
            .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 8)
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let daily { dailyBanner(daily) }
                    hardware
                    if expertNote { expertCard }
                    stepsList
                    tray
                    CreditsNote().padding(.top, 4)
                }
                .padding(.horizontal, 16).padding(.bottom, 16)
            }
            .onChange(of: current) { _, v in
                if let v { withAnimation { proxy.scrollTo("step\(v)", anchor: .center) } }
            }
        }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { toolbox }
        .background(Theme.bg)
        .navigationTitle(daily == nil ? mission.name : "Daily: " + mission.name)
        .inlineTitle()
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Stars(count: store.progress.stars[mission.id] ?? 0, size: 12) }
        }
        .overlay(alignment: .bottom) {
            if showResult, let result { resultCard(result).transition(.move(edge: .bottom).combined(with: .opacity)) }
        }
        .sheet(item: $info) { lib in LibraryDetail(lib: lib).environmentObject(store).presentationDetents([.medium, .large]) }
        .onAppear {
            scene.mission = mission.id
            scene.total = mission.steps.count
            shelf = store.data.categories.first?.id ?? "nerves"
        }
        .onDisappear { runTask?.cancel() }
        .task {
            // DEBUG autoplay: pass = the expert build; fail = the expert build missing the library for the middle step
            guard daily == nil, let a = store.autoplay, a.mission == mission.id else { return }
            store.autoplay = nil
            var b = mission.expertBuild
            if !a.pass {
                let r = store.engine.run(b, mission)
                if let k = r.steps[r.steps.count / 2].library { b.removeAll { $0 == k } }
            }
            try? await Task.sleep(for: .milliseconds(600))
            for k in b { toggle(k); try? await Task.sleep(for: .milliseconds(120)) }
            try? await Task.sleep(for: .milliseconds(400))
            run()
        }
    }

    // MARK: pieces

    private func dailyBanner(_ d: DailyChallenge) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "calendar.badge.clock").font(.system(size: 20, weight: .bold)).foregroundStyle(Theme.red)
            VStack(alignment: .leading, spacing: 2) {
                Text("Daily challenge · \(d.rule.title)").font(Theme.font(14, .heavy))
                Text(d.summary).font(Theme.font(13, .medium)).foregroundStyle(Theme.dim)
            }
            Spacer()
            if store.dailyDoneToday { Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.ok).font(.title2) }
        }
        .padding(12).card(14)
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.red.opacity(0.5), lineWidth: 1.5))
    }

    private var hardware: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Label(mission.gpu ? "GPU on board" : "CPU only", systemImage: mission.gpu ? "bolt.fill" : "cpu")
                    .font(Theme.font(12, .heavy)).foregroundStyle(mission.gpu ? Color(hex: "#00a862") : Theme.ink)
                    .padding(.horizontal, 8).padding(.vertical, 4).background(Theme.card, in: Capsule())
                Text(mission.subtitle).font(Theme.font(13, .semibold)).foregroundStyle(Theme.dim)
            }
            Text(mission.hardware).font(Theme.font(13, .medium)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var expertCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("One expert build (others work too)", systemImage: "lightbulb.fill").font(Theme.font(14, .heavy))
            Text(mission.why).font(Theme.font(13, .medium)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
            Text("Press Run to watch it.").font(Theme.font(13, .bold))
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading).card(14)
        .transition(.opacity)
    }

    private var stepsList: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Mission steps").font(Theme.font(16, .heavy))
            ForEach(Array(mission.steps.enumerated()), id: \.offset) { i, step in
                stepRow(i, step).id("step\(i)")
            }
        }
    }

    private func stepRow(_ i: Int, _ step: Mission.Step) -> some View {
        let outcome = i < shown.count ? shown[i] : nil
        let isCurrent = current == i && outcome == nil
        let failed = outcome?.passed == false
        return HStack(alignment: .top, spacing: 10) {
            ZStack {
                if isCurrent { ProgressView().controlSize(.small) }
                else if let o = outcome {
                    Image(systemName: o.passed ? "checkmark.circle.fill" : "xmark.octagon.fill")
                        .foregroundStyle(o.passed ? Theme.ok : Theme.bad)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Text("\(i + 1)").font(Theme.font(12, .heavy)).foregroundStyle(Theme.dim)
                        .frame(width: 22, height: 22).overlay(Circle().strokeBorder(Theme.line, lineWidth: 2))
                }
            }
            .font(.system(size: 20)).frame(width: 24, height: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(step.label).font(Theme.font(14, .semibold)).fixedSize(horizontal: false, vertical: true)
                if let o = outcome {
                    if let k = o.library, let l = store.data.library(k) {
                        Text("✓ " + l.name).font(Theme.font(12, .bold)).foregroundStyle(store.color(for: l))
                    } else if let tip = o.tip {
                        Text(tip).font(Theme.font(13, .semibold)).foregroundStyle(Theme.bad).fixedSize(horizontal: false, vertical: true)
                        Button { openFix(for: step) } label: {
                            Label("Open the right shelf", systemImage: "wrench.adjustable.fill").font(Theme.font(12, .heavy))
                        }
                        .buttonStyle(.borderless).padding(.top, 2)
                    }
                } else if isCurrent {
                    Text("checking…").font(Theme.font(12, .medium)).foregroundStyle(Theme.dim)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(failed ? Theme.bad.opacity(0.1) : Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(alignment: .leading) {
            Rectangle().fill(outcome == nil ? (isCurrent ? Theme.ink : Theme.line) : (failed ? Theme.bad : Theme.ok))
                .frame(width: 4).clipShape(RoundedRectangle(cornerRadius: 2))
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: shown.count)
    }

    private var tray: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Plugged into the robot").font(Theme.font(16, .heavy))
                Spacer()
                if !build.isEmpty && !running {
                    Button("Clear") { clear() }.font(Theme.font(13, .bold)).buttonStyle(.borderless)
                }
            }
            if build.isEmpty {
                Text("Nothing yet. Tap a library in the toolbox below to plug it in. Long-press one to read what it does.")
                    .font(Theme.font(13, .medium)).foregroundStyle(Theme.dim)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
            } else {
                FlowLayout {
                    ForEach(build, id: \.self) { k in
                        if let l = store.data.library(k) {
                            Button { toggle(k) } label: { LibraryChip(lib: l, color: store.color(for: l), compact: true, removable: true) }
                                .buttonStyle(.plain)
                                .transition(.scale(scale: 0.3).combined(with: .opacity))
                        }
                    }
                }
            }
        }
    }

    private var toolbox: some View {
        VStack(spacing: 10) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(store.data.categories) { c in
                            let count = build.filter { store.data.library($0)?.category == c.id }.count
                            Button {
                                withAnimation(.snappy) { shelf = c.id }
                                Feedback.shared.play(.tap)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: ShelfName.icon[c.id] ?? "circle").font(.system(size: 12, weight: .bold))
                                    Text(ShelfName.short[c.id] ?? c.name).font(Theme.font(13, .heavy))
                                    if count > 0 {
                                        Text("\(count)").font(.system(size: 11, weight: .heavy)).frame(minWidth: 16, minHeight: 16)
                                            .background(.white.opacity(0.3), in: Circle())
                                    }
                                }
                                .foregroundStyle(shelf == c.id ? .white : Color(hex: c.color))
                                .padding(.horizontal, 10).frame(minHeight: 34)
                                .background(shelf == c.id ? Color(hex: c.color) : Color(hex: c.color).opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain).id(c.id)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .onChange(of: shelf) { _, v in withAnimation { proxy.scrollTo(v, anchor: .center) } }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(store.data.category(shelf)?.name ?? "").font(Theme.font(12, .bold)).foregroundStyle(Theme.dim)
                ScrollView(.vertical, showsIndicators: false) {
                    FlowLayout {
                        ForEach(store.data.libraries.filter { $0.category == shelf }) { l in
                            Button { toggle(l.id) } label: {
                                LibraryChip(lib: l, color: store.color(for: l), plugged: build.contains(l.id))
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Text(l.blurb)
                                Button(build.contains(l.id) ? "Unplug" : "Plug in", systemImage: build.contains(l.id) ? "minus.circle" : "plus.circle") { toggle(l.id) }
                                Button("About \(l.name)", systemImage: "info.circle") { info = l }
                            }
                        }
                    }
                }
                .id(shelf)   // each shelf starts scrolled to the top
                .frame(height: 124)
            }
            .padding(.horizontal, 16)
            HStack(spacing: 8) {
                if daily == nil {
                    Button { showExpert() } label: { Image(systemName: "lightbulb") .accessibilityLabel("Show an expert build") }
                        .buttonStyle(GhostButtonStyle()).disabled(running)
                }
                Button { run() } label: {
                    Label(running ? "Running…" : "Run mission", systemImage: running ? "hourglass" : "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle(fill: Theme.red, text: .white))
                .disabled(running)
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 10).padding(.bottom, 6)
        .background(.regularMaterial)
        .overlay(alignment: .top) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    // MARK: result

    private func resultCard(_ r: RunResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if r.passed {
                HStack(alignment: .firstTextBaseline) {
                    AnimatedStars(count: r.stars)
                    Spacer()
                    Text("\(r.score)").font(Theme.font(34, .heavy)).contentTransition(.numericText())
                }
                Text("Mission complete with \(r.used.count) libraries." + (r.gym != nil ? " Practised in simulation first: +20." : " Tip: add a practice gym (simulator) for +20."))
                    .font(Theme.font(14, .semibold)).fixedSize(horizontal: false, vertical: true)
                if newBest { Text("New best for this mission!").font(Theme.font(13, .heavy)).foregroundStyle(Theme.gold) }
            } else {
                Text("Mission stopped").font(Theme.font(26, .heavy))
                Text("The robot got stuck at “\(r.failedStep?.label ?? "")”.").font(Theme.font(14, .semibold))
                if let tip = r.steps.last?.tip {
                    Label(tip, systemImage: "lightbulb.max.fill").font(Theme.font(13, .semibold)).foregroundStyle(Theme.bad)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.bad.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                }
            }
            // On a failed run the later steps never ran, so "not needed" notes would mislead; show them only on a pass.
            if r.passed && !r.notes.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(r.notes, id: \.self) { n in
                        Text("• " + n).font(Theme.font(12, .medium)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if !newLibs.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("New in your codex").font(Theme.font(12, .heavy)).foregroundStyle(Theme.dim)
                    FlowLayout(spacing: 4) {
                        ForEach(newLibs, id: \.self) { k in
                            if let l = store.data.library(k) { LibraryChip(lib: l, color: store.color(for: l), compact: true) }
                        }
                    }
                }
            }
            if let d = daily, let v = dailyVerdict {
                Label(v.isEmpty ? "Daily challenge done! Streak: \(store.streak) day\(store.streak == 1 ? "" : "s")" : "Daily rule not met: " + v,
                      systemImage: v.isEmpty ? "flame.fill" : "calendar.badge.exclamationmark")
                    .font(Theme.font(13, .heavy)).foregroundStyle(v.isEmpty ? Theme.red : Theme.dim)
                    .accessibilityHint(d.summary)
            }
            HStack(spacing: 8) {
                Button { withAnimation { showResult = false } } label: { Text(r.passed ? "Tweak build" : "Close") }
                    .buttonStyle(GhostButtonStyle())
                if r.passed, daily == nil, let next = store.nextMission(after: mission) {
                    Button { onNext(next) } label: { Label("Next: \(next.name)", systemImage: "arrow.right").frame(maxWidth: .infinity) }
                        .buttonStyle(PrimaryButtonStyle())
                } else if r.passed {
                    Button { dismiss() } label: {
                        Label(daily == nil ? "Campaign complete!" : "Back to missions", systemImage: daily == nil ? "trophy.fill" : "house.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                } else if !r.passed {
                    Button { withAnimation { showResult = false }; openFix(for: r.failedStep!) } label: {
                        Label("Open the right shelf", systemImage: "wrench.adjustable.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
            }
        }
        .padding(16)
        .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 20, y: 6)
        .padding(10)
    }

    // MARK: actions

    private func toggle(_ k: String) {
        guard !running, let l = store.data.library(k) else { return }
        resetRun()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            if let i = build.firstIndex(of: k) {
                build.remove(at: i)
                Feedback.shared.play(.unsnap); Feedback.shared.haptic(.light)
            } else {
                build.append(k)
                Feedback.shared.play(.snap); Feedback.shared.haptic(.rigid)
                if let o = Organ.forCategory(l.category) { scene.snap = o; scene.snapAt = Date() }
            }
        }
        scene.on = Set(build.compactMap { store.data.library($0).flatMap { Organ.forCategory($0.category) } })
    }

    private func clear() {
        resetRun()
        withAnimation { build.removeAll(); expertNote = false }
        scene.on = []
        Feedback.shared.play(.unsnap)
    }

    private func showExpert() {
        resetRun()
        withAnimation(.spring) { build = mission.expertBuild; expertNote = true }
        scene.on = Set(build.compactMap { store.data.library($0).flatMap { Organ.forCategory($0.category) } })
        scene.snap = .brain; scene.snapAt = Date()
        Feedback.shared.play(.snap); Feedback.shared.haptic(.medium)
    }

    private func resetRun() {
        shown = []; current = nil; result = nil
        withAnimation { showResult = false }
        scene.lit = [:]; scene.done = false; scene.passed = 0; scene.action = nil
        dailyVerdict = nil; newLibs = []; newBest = false
    }

    private func openFix(for step: Mission.Step) {
        let cap = store.engine.fixCapability(mission, step.capability, build: build)
        if let l = store.engine.firstProvider(cap, mission) {
            withAnimation(.snappy) { shelf = l.category }
            Feedback.shared.haptic(.light)
        }
    }

    private func run() {
        guard !running else { return }
        resetRun()
        withAnimation { expertNote = false }
        running = true
        let r = store.engine.run(build, mission)
        Feedback.shared.haptic(.medium)
        runTask = Task { @MainActor in
            for (i, o) in r.steps.enumerated() {
                current = i
                let organ = Organ(rawValue: o.step.organ)
                scene.action = organ; scene.actionAt = Date()
                try? await Task.sleep(for: .milliseconds(620))
                if Task.isCancelled { return }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { shown.append(o) }
                if let organ { scene.lit[organ] = o.passed }
                if o.passed {
                    scene.passed = i + 1
                    Feedback.shared.play(.step); Feedback.shared.haptic(.light)
                } else {
                    scene.failAt = Date()
                    Feedback.shared.play(.fail); Feedback.shared.haptic(.error)
                }
            }
            current = nil; scene.action = nil
            if r.gym != nil { scene.lit[.gym] = true }
            if r.passed {
                scene.done = true; scene.winAt = Date()
                Feedback.shared.play(.win); Feedback.shared.haptic(.success)
            }
            var p = store.progress
            let rec = p.record(r, mission: mission)
            if let d = daily {
                let v = d.check(build, r, data: store.data) ?? ""
                dailyVerdict = v
                if v.isEmpty { p.markDaily(Date()) }
            }
            store.progress = p
            newLibs = rec.newLibraries; newBest = rec.newBest
            result = r
            try? await Task.sleep(for: .milliseconds(r.passed ? 450 : 250))
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { showResult = true }
            running = false
        }
    }
}

/// Stars that pop in one at a time with a chime.
struct AnimatedStars: View {
    var count: Int
    @State private var shown = 0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < shown ? "star.fill" : "star")
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundStyle(i < shown ? Theme.gold : Theme.dim.opacity(0.4))
                    .scaleEffect(i < shown ? 1 : 0.7)
                    .animation(.spring(response: 0.3, dampingFraction: 0.45), value: shown)
            }
        }
        .accessibilityLabel("\(count) of 3 stars")
        .task {
            for i in 0..<count {
                try? await Task.sleep(for: .milliseconds(i == 0 ? 150 : 260))
                shown = i + 1
                Feedback.shared.play(.star); Feedback.shared.haptic(.light)
            }
        }
    }
}
