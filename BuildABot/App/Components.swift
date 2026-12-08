import SwiftUI

/// Wraps children onto new lines, like CSS flex-wrap.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    var lineSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, lineH: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > maxW { y += lineH + lineSpacing; x = 0; lineH = 0 }
            x += s.width + spacing; lineH = max(lineH, s.height); widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + lineH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, lineH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX && x + s.width > bounds.maxX { y += lineH + lineSpacing; x = bounds.minX; lineH = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing; lineH = max(lineH, s.height)
        }
    }
}

/// A library chip in its category colour.
struct LibraryChip: View {
    var lib: Library
    var color: Color
    var plugged = false
    var compact = false
    var removable = false

    var body: some View {
        HStack(spacing: 4) {
            if removable { Image(systemName: "xmark").font(.system(size: 9, weight: .heavy)).opacity(0.8) }
            if plugged && !removable { Image(systemName: "checkmark").font(.system(size: 10, weight: .heavy)) }
            Text(lib.name).font(Theme.font(compact ? 12 : 13, .bold)).lineLimit(1)
            if lib.gpu == 1 {
                Text("GPU").font(.system(size: 9, weight: .heavy)).padding(.horizontal, 4).padding(.vertical, 1)
                    .background(.white.opacity(0.25), in: Capsule())
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, compact ? 10 : 12)
        .frame(minHeight: compact ? 32 : 38)
        .background(color, in: Capsule())
        .opacity(plugged && !removable ? 0.35 : 1)
        .contentShape(Capsule())
        .accessibilityLabel(lib.name + (lib.gpu == 1 ? ", needs an NVIDIA GPU" : "") + (plugged ? ", plugged in" : ""))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var fill: Color = Theme.ink
    var text: Color = Theme.bg
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(16, .heavy))
            .foregroundStyle(text)
            .padding(.horizontal, 18).frame(minHeight: 50)
            .background(fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(14, .bold))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 14).frame(minHeight: 50)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line, lineWidth: 2))
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}

/// Footer note required on every public Wenzel game/video surface.
struct CreditsNote: View {
    var body: some View {
        Text("A simplified illustration, not a design tool: real robots wire these libraries together with far more choices and glue code, and many builds can work. Library roles follow each project's own docs. Not affiliated with any of the projects named. Made with Claude Opus 5.5.")
            .font(Theme.font(12, .medium))
            .foregroundStyle(Theme.dim)
            .fixedSize(horizontal: false, vertical: true)
    }
}

enum Links {
    static let channel = URL(string: "https://www.youtube.com/@wenzelrobotics")!
    /// Searches the channel for the library's Robot Toolbox episode (no per-episode URLs are hard-coded).
    static func episode(_ lib: Library) -> URL {
        let q = (lib.name + " Robot Toolbox").addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? lib.name
        return URL(string: "https://www.youtube.com/@wenzelrobotics/search?query=\(q)")!
    }
}

/// Short names for the toolbox tabs; the full names come from the data.
enum ShelfName {
    static let short: [String: String] = [
        "nerves": "Nerves", "orchestration": "Brain", "perception": "Eyes", "slam": "Place",
        "motion": "Arm", "control": "Muscles", "math": "Math", "sim": "Gym",
    ]
    static let icon: [String: String] = [
        "nerves": "point.3.connected.trianglepath.dotted", "orchestration": "brain", "perception": "eye",
        "slam": "map", "motion": "arrow.triangle.turn.up.right.diamond", "control": "gearshape.2",
        "math": "function", "sim": "cube.transparent",
    ]
}
