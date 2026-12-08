import SwiftUI
import CoreText
#if os(iOS)
import UIKit
#else
import AppKit
#endif

enum Theme {
    static let red = Color(hex: "#d0021b")
    static let ok = Color(hex: "#00a862")
    static let bad = Color(hex: "#e4002b")
    static let gold = Color(hex: "#f5b400")
    static let ink = Color.dynamic(light: "#111111", dark: "#eef0f4")
    static let dim = Color.dynamic(light: "#5b606b", dark: "#9aa1ad")
    static let line = Color.dynamic(light: "#e3e5ea", dark: "#262a33")
    static let card = Color.dynamic(light: "#f6f7f9", dark: "#161920")
    static let bg = Color.dynamic(light: "#ffffff", dark: "#0e1015")
    static let stage = Color.dynamic(light: "#ffffff", dark: "#0b0d12")

    /// Montserrat if its font file is bundled in Resources/Fonts, otherwise the system font.
    static func font(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        hasMontserrat ? .custom("Montserrat", size: size).weight(weight) : .system(size: size, weight: weight, design: .default)
    }

    private(set) static var hasMontserrat = false

    static func registerFonts() {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [])
            + (Bundle.main.urls(forResourcesWithExtension: "otf", subdirectory: nil) ?? [])
        for u in urls { CTFontManagerRegisterFontsForURL(u as CFURL, .process, nil) }
        #if os(iOS)
        hasMontserrat = UIFont.familyNames.contains("Montserrat")
        #else
        hasMontserrat = NSFontManager.shared.availableFontFamilies.contains("Montserrat")
        #endif
    }
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        let v = UInt64(s, radix: 16) ?? 0
        self.init(.sRGB, red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255)
    }

    static func dynamic(light: String, dark: String) -> Color {
        #if os(iOS)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
        #else
        return Color(NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(Color(hex: dark)) : NSColor(Color(hex: light)) })
        #endif
    }
}

/// Wenzel Robotics wordmark: red dot + name.
struct Wordmark: View {
    var size: CGFloat = 13
    var body: some View {
        HStack(spacing: size * 0.6) {
            Circle().fill(Theme.red).frame(width: size * 1.1, height: size * 1.1)
            Text("WENZEL ROBOTICS").font(Theme.font(size, .heavy)).tracking(size * 0.04)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Wenzel Robotics")
    }
}

struct Stars: View {
    var count: Int
    var size: CGFloat = 14
    var body: some View {
        HStack(spacing: 1) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < count ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i < count ? Theme.gold : Theme.dim.opacity(0.5))
            }
        }
        .accessibilityLabel("\(count) of 3 stars")
    }
}

extension View {
    func card(_ radius: CGFloat = 18) -> some View {
        background(Theme.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    @ViewBuilder func inlineTitle() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }
}
