import SwiftUI

@main
struct BuildABotApp: App {
    @StateObject private var store: GameStore

    init() {
        Theme.registerFonts()
        _store = StateObject(wrappedValue: GameStore())
    }

    var body: some Scene {
        #if os(macOS)
        // Mac preview build only (tools/mac_preview.sh): a phone-sized window.
        window.defaultSize(width: 393, height: 852)
        #else
        window
        #endif
    }

    private var window: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .tint(Theme.ink)
        }
    }
}
