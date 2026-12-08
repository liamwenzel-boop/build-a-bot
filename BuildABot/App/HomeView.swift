import SwiftUI

enum Route: Hashable {
    case mission(String)
    case daily
    case codex
}

struct HomeView: View {
    @EnvironmentObject var store: GameStore
    @State private var path: [Route] = []
    @State private var showAbout = false

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    statsRow
                    if !store.seenHowTo { howTo }
                    dailyCard
                    campaign
                    CreditsNote()
                    Button("About and settings") { showAbout = true }.font(Theme.font(13, .bold)).buttonStyle(.borderless)
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationDestination(for: Route.self) { r in
                switch r {
                case .mission(let id):
                    if let m = store.data.mission(id) {
                        MissionView(mission: m, onNext: { next in path = [.mission(next.id)] }).id(id)
                    }
                case .daily:
                    MissionView(mission: store.today.mission, daily: store.today)
                case .codex:
                    CodexView()
                }
            }
            .sheet(isPresented: $showAbout) { AboutView().environmentObject(store) }
            .onAppear { if let a = store.autoplay { path = [.mission(a.mission)] } }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Wordmark()
            Text("Build-a-Bot").font(Theme.font(38, .heavy))
            Text("Robot Toolbox · Plug open-source libraries into a home helper robot and see which step works.")
                .font(Theme.font(15, .medium)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 8)
    }

    private var statsRow: some View {
        HStack(spacing: 8) {
            stat("star.fill", Theme.gold, "\(store.progress.totalStars)/\(store.maxStars)", "stars")
            stat("flame.fill", Theme.red, "\(store.streak)", "day streak")
            Button { path.append(.codex) } label: {
                stat("books.vertical.fill", Color(hex: "#9575ff"), "\(store.progress.discovered.count)/\(store.data.libraries.count)", "codex")
            }
            .buttonStyle(.plain)
        }
    }

    private func stat(_ icon: String, _ color: Color, _ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Image(systemName: icon).foregroundStyle(color).font(.system(size: 14, weight: .bold))
                Text(value).font(Theme.font(18, .heavy)).monospacedDigit()
            }
            Text(label).font(Theme.font(11, .semibold)).foregroundStyle(Theme.dim)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12).card(14)
        .accessibilityElement(children: .combine)
    }

    private var howTo: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("How to play").font(Theme.font(16, .heavy))
                Spacer()
                Button { withAnimation { store.seenHowTo = true } } label: { Image(systemName: "xmark").accessibilityLabel("Dismiss") }
                    .buttonStyle(.borderless)
            }
            ForEach(["Pick a mission. Each robot has its own hardware: some have an NVIDIA GPU, some are CPU only.",
                     "Tap libraries in the toolbox to plug them into the robot.",
                     "Press Run. Every step needs a library that can actually run; red lines tell you what's missing.",
                     "Extra libraries cost points. A practice gym (simulator) earns a bonus."], id: \.self) { s in
                Label(s, systemImage: "circle.fill").labelStyle(Bullet()).font(Theme.font(13, .medium))
            }
        }
        .padding(14).card()
    }

    private var dailyCard: some View {
        let d = store.today
        return Button { path.append(.daily) } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(Theme.red)
                    Image(systemName: store.dailyDoneToday ? "checkmark" : "calendar").font(.system(size: 22, weight: .heavy)).foregroundStyle(.white)
                }
                .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Daily challenge").font(Theme.font(12, .heavy)).foregroundStyle(Theme.red)
                    Text("\(d.mission.name) · \(d.rule.title)").font(Theme.font(16, .heavy))
                    Text(store.dailyDoneToday ? "Done for today. Come back tomorrow to keep your streak." : d.summary)
                        .font(Theme.font(12, .medium)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(Theme.dim)
            }
            .padding(12).card()
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.red.opacity(0.35), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    private var campaign: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Campaign").font(Theme.font(20, .heavy)).padding(.bottom, 10)
            ForEach(Array(store.data.missions.enumerated()), id: \.element.id) { i, m in
                let unlocked = store.progress.isUnlocked(i, in: store.data.missions)
                let stars = store.progress.stars[m.id] ?? 0
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 0) {
                        ZStack {
                            Circle().fill(stars > 0 ? Theme.ok : (unlocked ? Theme.ink : Theme.line))
                            if unlocked {
                                Text("\(i + 1)").font(Theme.font(15, .heavy)).foregroundStyle(stars > 0 ? .white : Theme.bg)
                            } else {
                                Image(systemName: "lock.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.dim)
                            }
                        }
                        .frame(width: 34, height: 34)
                        if i < store.data.missions.count - 1 {
                            Rectangle().fill(stars > 0 ? Theme.ok : Theme.line).frame(width: 3).frame(minHeight: 30)
                        }
                    }
                    Button { if unlocked { Feedback.shared.play(.tap); path.append(.mission(m.id)) } } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(m.name).font(Theme.font(16, .heavy))
                                Text(m.subtitle + (m.gpu ? " · GPU on board" : " · CPU only"))
                                    .font(Theme.font(12, .medium)).foregroundStyle(Theme.dim)
                                if !unlocked {
                                    Text("Earn a star on mission \(i) to unlock").font(Theme.font(11, .bold)).foregroundStyle(Theme.dim)
                                }
                            }
                            Spacer(minLength: 4)
                            if unlocked { Stars(count: stars, size: 13) }
                        }
                        .padding(12).card(14)
                        .opacity(unlocked ? 1 : 0.55)
                    }
                    .buttonStyle(.plain)
                    .disabled(!unlocked)
                    .padding(.bottom, 10)
                }
            }
        }
    }
}

struct Bullet: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Circle().fill(Theme.red).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] }
            configuration.title.fixedSize(horizontal: false, vertical: true)
        }
    }
}
