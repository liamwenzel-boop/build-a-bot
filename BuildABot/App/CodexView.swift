import SwiftUI

/// The library codex: fills in as each library takes part in a passing run.
struct CodexView: View {
    @EnvironmentObject var store: GameStore
    @State private var selected: Library? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Use a library in a passing run to unlock its page. Every library here has its own Robot Toolbox episode.")
                    .font(Theme.font(13, .medium)).foregroundStyle(Theme.dim)
                ProgressView(value: Double(store.progress.discovered.count), total: Double(store.data.libraries.count))
                    .tint(Theme.red)
                ForEach(store.data.categories) { c in
                    let libs = store.data.libraries.filter { $0.category == c.id }
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 3).fill(Color(hex: c.color)).frame(width: 10, height: 10)
                            Text(c.name).font(Theme.font(14, .heavy))
                        }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                            ForEach(libs) { l in
                                let known = store.progress.discovered.contains(l.id)
                                Button { if known { selected = l } else { Feedback.shared.haptic(.light) } } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(known ? l.name : "???").font(Theme.font(14, .heavy)).foregroundStyle(known ? .white : Theme.dim)
                                        Text(known ? l.blurb : "Not discovered yet").font(Theme.font(11, .medium))
                                            .foregroundStyle(known ? .white.opacity(0.9) : Theme.dim).lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
                                    .padding(10)
                                    .background(known ? Color(hex: c.color) : Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(hex: c.color).opacity(known ? 0 : 0.5), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(known ? l.name : "Undiscovered \(c.name) library")
                            }
                        }
                    }
                }
                CreditsNote()
            }
            .padding(16)
        }
        .background(Theme.bg)
        .navigationTitle("Codex \(store.progress.discovered.count)/\(store.data.libraries.count)")
        .inlineTitle()
        .sheet(item: $selected) { l in LibraryDetail(lib: l).environmentObject(store).presentationDetents([.medium, .large]) }
    }
}

struct LibraryDetail: View {
    @EnvironmentObject var store: GameStore
    let lib: Library

    var body: some View {
        let color = store.color(for: lib)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Circle().fill(color).frame(width: 14, height: 14)
                    Text(store.data.category(lib.category)?.name ?? "").font(Theme.font(13, .bold)).foregroundStyle(Theme.dim)
                }
                Text(lib.name).font(Theme.font(30, .heavy))
                Text(lib.blurb).font(Theme.font(16, .medium)).fixedSize(horizontal: false, vertical: true)
                row("Gives the robot", lib.provides.map(Capability.word).joined(separator: ", "))
                if !lib.needs.isEmpty { row("Needs first", lib.needs.map(Capability.word).joined(separator: ", ")) }
                row("Hardware", lib.gpu == 1 ? "Needs an NVIDIA GPU" : lib.gpu == 2 ? "Runs best on a GPU (strongly recommended)" : "Runs on a CPU")
                let inMissions = store.data.missions.filter { $0.expertBuild.contains(lib.id) }.map(\.name)
                if !inMissions.isEmpty { row("In the expert build for", inMissions.joined(separator: ", ")) }
                if lib.id == "eigen" { row("Note", "Already pulled in by " + store.data.eigenUsers.compactMap { store.data.library($0)?.name }.prefix(4).joined(separator: ", ") + " and others.") }
                Link(destination: Links.episode(lib)) {
                    Label("Find its Robot Toolbox episode", systemImage: "play.rectangle.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle(fill: Theme.red, text: .white))
                Text("Opens youtube.com/@wenzelrobotics. \(lib.name) is not affiliated with Wenzel Robotics.")
                    .font(Theme.font(11, .medium)).foregroundStyle(Theme.dim)
            }
            .padding(20)
        }
        .background(Theme.bg)
    }

    private func row(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(k).font(Theme.font(12, .heavy)).foregroundStyle(Theme.dim)
            Text(v).font(Theme.font(14, .semibold)).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct AboutView: View {
    @EnvironmentObject var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Wordmark()
                        Text("Build-a-Bot is a puzzle game from the Robot Toolbox series, a set of explainers on open-source robotics libraries.")
                            .font(Theme.font(14, .medium))
                        Link("youtube.com/@wenzelrobotics", destination: Links.channel).font(Theme.font(14, .bold))
                    }
                    .padding(.vertical, 4)
                }
                Section("Settings") {
                    Toggle("Sound", isOn: $store.soundOn)
                    Toggle("Haptics", isOn: $store.hapticsOn)
                    Toggle("Show how to play", isOn: Binding(get: { !store.seenHowTo }, set: { store.seenHowTo = !$0 }))
                }
                Section("Fine print") {
                    CreditsNote()
                    Text("Library names belong to their projects. The robot, missions and scores are a simplified illustration and say nothing about how well any library performs.")
                        .font(Theme.font(12, .medium)).foregroundStyle(Theme.dim)
                }
                Section {
                    Button("Reset progress", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("About")
            .inlineTitle()
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .confirmationDialog("Reset all stars, codex and streak?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset", role: .destructive) { store.resetProgress() }
            }
        }
    }
}
