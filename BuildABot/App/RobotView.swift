import SwiftUI

/// What the robot stage should show. Times drive the animations.
struct RobotScene: Equatable {
    var on: Set<Organ> = []                 // organs with a library plugged in
    var lit: [Organ: Bool] = [:]            // true = step passed (glow), false = failed (red)
    var action: Organ? = nil                // organ acting out the current step
    var actionAt: Date = .distantPast
    var snap: Organ? = nil                  // organ that just got a library
    var snapAt: Date = .distantPast
    var failAt: Date = .distantPast
    var winAt: Date = .distantPast
    var mission: String = ""
    var done = false                        // mission passed: props show the finished state
    var passed = 0                          // steps passed so far
    var total = 1
}

/// The series robot (wheeled base, one arm, depth camera), drawn in the web game's 480×300 frame.
struct RobotView: View {
    var scene: RobotScene

    static let colors: [Organ: Color] = [
        .nerves: Color(hex: "#ff4081"), .brain: Color(hex: "#ff4081"), .eyes: Color(hex: "#9575ff"),
        .place: Color(hex: "#00bfa5"), .arm: Color(hex: "#ff8a00"), .muscle: Color(hex: "#409cff"),
        .math: Color(hex: "#a4b000"), .gym: Color(hex: "#00c853"),
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60)) { tl in
            Canvas { ctx, size in
                draw(&ctx, size: size, now: tl.date)
            }
        }
        .aspectRatio(480 / 300, contentMode: .fit)
        .background(Grid().stroke(Theme.line, lineWidth: 1))
        .background(Theme.stage)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line, style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let parts = Organ.allCases.filter { scene.on.contains($0) }.map(\.rawValue)
        return parts.isEmpty ? "Robot with nothing plugged in" : "Robot with parts powered: " + parts.joined(separator: ", ")
    }

    // MARK: drawing

    private func progress(_ since: Date, _ now: Date, _ dur: Double) -> Double? {
        let t = now.timeIntervalSince(since)
        return (t >= 0 && t <= dur) ? t / dur : nil
    }

    private func draw(_ ctx: inout GraphicsContext, size: CGSize, now: Date) {
        let s = min(size.width / 480, size.height / 300)
        ctx.translateBy(x: (size.width - 480 * s) / 2, y: (size.height - 300 * s) / 2)
        ctx.scaleBy(x: s, y: s)
        let t = now.timeIntervalSinceReferenceDate

        // motion for this frame
        var dx = 0.0, dy = 0.0, shoulder = 0.0, elbow = 0.0, pupil = 0.0, brainScale = 1.0, dash = 0.0
        if !scene.on.isEmpty { dy += 1.5 * sin(t * 2.2) }
        if let a = scene.action, let p = progress(scene.actionAt, now, 0.6) {
            let k = sin(.pi * p)
            switch a {
            case .place: dx += 24 * k
            case .arm: shoulder = -0.32 * k; elbow = 0.55 * k
            case .eyes: pupil = 5 * sin(2 * .pi * p * 1.5)
            case .brain: brainScale = 1 + 0.14 * k
            case .nerves: dash = p * 60
            case .muscle: elbow = 0.18 * sin(2 * .pi * p * 2)
            default: break
            }
        }
        if let p = progress(scene.failAt, now, 0.5) { dx += 7 * sin(p * 40) * (1 - p) }
        if let p = progress(scene.winAt, now, 1.0) { dy -= 16 * abs(sin(.pi * p * 2)) * (1 - p * 0.5) }
        if scene.done && ["mug", "stack"].contains(scene.mission) { shoulder += -0.12 }

        func snapScale(_ o: Organ) -> Double {
            guard scene.snap == o, let p = progress(scene.snapAt, now, 0.35) else { return 1 }
            return 1 + 0.18 * sin(.pi * p)
        }

        // gym (not part of the moving robot)
        organ(&ctx, .gym) { c in
            let col = Self.colors[.gym]!
            c.stroke(Path(roundedRect: CGRect(x: 24, y: 40, width: 110, height: 74), cornerRadius: 10), with: .color(col),
                     style: StrokeStyle(lineWidth: 4, dash: [6, 5], dashPhase: scene.lit[.gym] == true ? -t * 20 : 0))
            var m = Path(); m.move(to: .init(x: 48, y: 96)); m.addLine(to: .init(x: 66, y: 74)); m.addLine(to: .init(x: 80, y: 88))
            m.addLine(to: .init(x: 92, y: 78)); m.addLine(to: .init(x: 110, y: 96))
            c.stroke(m, with: .color(col), lineWidth: 4)
            c.draw(Text("practice in sim").font(.system(size: 13, weight: .bold)).foregroundColor(col), at: .init(x: 79, y: 130))
        }

        drawProps(&ctx, now: now, t: t, robotDX: dx, shoulder: shoulder, elbow: elbow)

        // the robot itself
        var r = ctx
        r.translateBy(x: dx, y: dy)

        organ(&r, .place, scale: snapScale(.place), anchor: .init(x: 250, y: 230)) { c in
            let col = Self.colors[.place]!
            c.fill(Path(roundedRect: CGRect(x: 150, y: 205, width: 200, height: 50), cornerRadius: 12), with: .color(col))
            c.fill(Path(roundedRect: CGRect(x: 232, y: 190, width: 36, height: 16), cornerRadius: 6), with: .color(Color(hex: "#00897b")))
            for cx in [185.0, 315.0] {
                c.fill(Path(ellipseIn: CGRect(x: cx - 18, y: 244, width: 36, height: 36)), with: .color(Color(hex: "#222222")))
                let rot = -dx / 18   // wheels roll with the base
                var sp = Path()
                for i in 0..<3 {
                    let a = rot + Double(i) * .pi / 3
                    sp.move(to: .init(x: cx - 11 * cos(a), y: 262 - 11 * sin(a)))
                    sp.addLine(to: .init(x: cx + 11 * cos(a), y: 262 + 11 * sin(a)))
                }
                c.stroke(sp, with: .color(.gray), lineWidth: 2.5)
            }
        }
        organ(&r, .nerves, scale: snapScale(.nerves), anchor: .init(x: 250, y: 160)) { c in
            var p = Path()
            p.move(to: .init(x: 250, y: 205)); p.addLine(to: .init(x: 250, y: 110))
            p.move(to: .init(x: 250, y: 150)); p.addLine(to: .init(x: 300, y: 150))
            p.move(to: .init(x: 250, y: 120)); p.addLine(to: .init(x: 215, y: 120))
            c.stroke(p, with: .color(Self.colors[.nerves]!), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            if dash > 0 {
                c.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [4, 14], dashPhase: -dash))
            }
        }
        r.fill(Path(roundedRect: CGRect(x: 238, y: 95, width: 24, height: 112), cornerRadius: 6), with: .color(Color(hex: "#9aa1ad").opacity(0.6)))
        organ(&r, .brain, scale: snapScale(.brain) * brainScale, anchor: .init(x: 250, y: 145)) { c in
            c.fill(Path(roundedRect: CGRect(x: 222, y: 128, width: 56, height: 34), cornerRadius: 8), with: .color(Self.colors[.brain]!))
            var p = Path()
            p.move(to: .init(x: 232, y: 145)); p.addLine(to: .init(x: 268, y: 145))
            p.move(to: .init(x: 240, y: 136)); p.addLine(to: .init(x: 240, y: 154))
            p.move(to: .init(x: 260, y: 136)); p.addLine(to: .init(x: 260, y: 154))
            c.stroke(p, with: .color(.white), lineWidth: 3)
        }
        organ(&r, .eyes, scale: snapScale(.eyes), anchor: .init(x: 250, y: 81)) { c in
            c.fill(Path(roundedRect: CGRect(x: 208, y: 62, width: 84, height: 38), cornerRadius: 12), with: .color(Self.colors[.eyes]!))
            let blink = (t.truncatingRemainder(dividingBy: 4.0) < 0.12) ? 0.2 : 1.0
            for cx in [232.0, 268.0] {
                c.fill(Path(ellipseIn: CGRect(x: cx - 10, y: 81 - 10 * blink, width: 20, height: 20 * blink)), with: .color(.white))
                c.fill(Path(ellipseIn: CGRect(x: cx - 4 + pupil, y: 77, width: 8, height: 8 * blink)), with: .color(Color(hex: "#111111")))
            }
        }
        let (sh, el, hand) = armPoints(shoulder: shoulder, elbow: elbow)
        organ(&r, .arm, scale: snapScale(.arm), anchor: el) { c in
            var p = Path(); p.move(to: sh); p.addLine(to: el); p.addLine(to: hand)
            c.stroke(p, with: .color(Self.colors[.arm]!), style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round))
            var g = Path()
            g.move(to: hand); g.addLine(to: .init(x: hand.x + 18, y: hand.y + 10))
            g.move(to: hand); g.addLine(to: .init(x: hand.x + 6, y: hand.y + 20))
            c.stroke(g, with: .color(Self.colors[.arm]!), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        }
        organ(&r, .muscle, scale: snapScale(.muscle), anchor: el) { c in
            let col = Self.colors[.muscle]!
            for (pt, rad) in [(sh, 10.0), (el, 10.0), (hand, 8.0)] {
                c.fill(Path(ellipseIn: CGRect(x: pt.x - rad, y: pt.y - rad, width: rad * 2, height: rad * 2)), with: .color(col))
            }
        }
        organ(&r, .math, scale: snapScale(.math), anchor: .init(x: 192, y: 226)) { c in
            c.fill(Path(roundedRect: CGRect(x: 170, y: 215, width: 44, height: 22), cornerRadius: 5), with: .color(Color(hex: "#cddc39")))
            c.draw(Text("Ax=b").font(.system(size: 12, weight: .heavy)).foregroundColor(Color(hex: "#333333")), at: .init(x: 192, y: 226))
        }
        // things the robot carries, drawn on top of the gripper
        if scene.done && scene.mission == "mug" { drawMug(&r, at: CGPoint(x: hand.x + 6, y: hand.y + 6)) }
    }

    private func armPoints(shoulder: Double, elbow: Double) -> (CGPoint, CGPoint, CGPoint) {
        let sh = CGPoint(x: 290, y: 150)
        let l1 = hypot(70.0, 38.0), a1 = atan2(-38.0, 70.0) + shoulder
        let el = CGPoint(x: sh.x + l1 * cos(a1), y: sh.y + l1 * sin(a1))
        let l2 = hypot(50.0, 38.0), a2 = atan2(38.0, 50.0) + shoulder + elbow
        let hand = CGPoint(x: el.x + l2 * cos(a2), y: el.y + l2 * sin(a2))
        return (sh, el, hand)
    }

    /// Draws one body part with its plugged/passed/failed look.
    private func organ(_ ctx: inout GraphicsContext, _ o: Organ, scale: Double = 1, anchor: CGPoint = .zero,
                       _ body: (inout GraphicsContext) -> Void) {
        ctx.drawLayer { c in
            if scale != 1 {
                c.translateBy(x: anchor.x, y: anchor.y); c.scaleBy(x: scale, y: scale); c.translateBy(x: -anchor.x, y: -anchor.y)
            }
            c.opacity = scene.on.contains(o) || scene.lit[o] != nil ? 1 : 0.32
            if let ok = scene.lit[o] {
                c.addFilter(.shadow(color: ok ? Self.colors[o]! : Theme.bad, radius: 9))
            } else if scene.action == o || scale != 1 {
                c.addFilter(.shadow(color: Self.colors[o]!.opacity(0.8), radius: 7))
            }
            body(&c)
        }
    }

    // MARK: mission props (what the robot acts on)

    private func drawProps(_ ctx: inout GraphicsContext, now: Date, t: Double, robotDX: Double, shoulder: Double, elbow: Double) {
        let ink = Color(hex: "#6b7280"), done = scene.done
        let frac = Double(scene.passed) / Double(max(scene.total, 1))
        switch scene.mission {
        case "dock":
            ctx.fill(Path(roundedRect: CGRect(x: 432, y: 200, width: 34, height: 80), cornerRadius: 6), with: .color(ink))
            drawTag(&ctx, CGRect(x: 437, y: 208, width: 24, height: 24))
            if done {
                var bolt = Path()
                bolt.move(to: .init(x: 452, y: 240)); bolt.addLine(to: .init(x: 444, y: 256)); bolt.addLine(to: .init(x: 451, y: 256))
                bolt.addLine(to: .init(x: 446, y: 272)); bolt.addLine(to: .init(x: 458, y: 252)); bolt.addLine(to: .init(x: 451, y: 252)); bolt.closeSubpath()
                var c = ctx; c.addFilter(.shadow(color: Theme.ok, radius: 8)); c.fill(bolt, with: .color(Color(hex: "#ffd60a")))
            }
        case "map":
            let box = CGRect(x: 352, y: 18, width: 110, height: 76)
            ctx.fill(Path(roundedRect: box, cornerRadius: 6), with: .color(Theme.card))
            ctx.stroke(Path(roundedRect: box, cornerRadius: 6), with: .color(ink.opacity(0.5)), lineWidth: 1)
            // rooms appear as the robot explores
            let rooms = [CGRect(x: 358, y: 24, width: 46, height: 30), CGRect(x: 408, y: 24, width: 48, height: 30),
                         CGRect(x: 358, y: 58, width: 30, height: 30), CGRect(x: 392, y: 58, width: 64, height: 30)]
            let shown = done ? rooms.count : Int(frac * Double(rooms.count))
            for (i, rc) in rooms.enumerated() where i < shown {
                ctx.stroke(Path(rc), with: .color(Self.colors[.place]!), lineWidth: 2.5)
            }
            if shown > 0 {
                let p = rooms[min(shown, rooms.count) - 1]
                ctx.fill(Path(ellipseIn: CGRect(x: p.midX - 3, y: p.midY - 3, width: 6, height: 6)), with: .color(Theme.red))
            }
        case "drawer":
            ctx.fill(Path(roundedRect: CGRect(x: 436, y: 120, width: 40, height: 140), cornerRadius: 4), with: .color(ink.opacity(0.85)))
            let out = done ? 26.0 : 0
            let d = CGRect(x: 436 - out, y: 150, width: 40, height: 30)
            ctx.fill(Path(roundedRect: d, cornerRadius: 3), with: .color(Color(hex: "#9ca3af")))
            ctx.fill(Path(roundedRect: CGRect(x: d.minX - 6, y: d.midY - 3, width: 8, height: 6), cornerRadius: 2), with: .color(Color(hex: "#374151")))
            drawTag(&ctx, CGRect(x: d.minX + 20, y: d.minY + 5, width: 12, height: 12))
        case "stack":
            ctx.fill(Path(CGRect(x: 395, y: 200, width: 85, height: 5)), with: .color(ink))
            let cols = [Color(hex: "#ff8a00"), Color(hex: "#409cff"), Color(hex: "#00bfa5")]
            for i in 0..<3 {
                let rc = done ? CGRect(x: 445, y: 182 - Double(i) * 18, width: 18, height: 18)
                              : CGRect(x: 405 + Double(i) * 24, y: 182, width: 18, height: 18)
                ctx.fill(Path(roundedRect: rc, cornerRadius: 3), with: .color(cols[i]))
                drawTag(&ctx, rc.insetBy(dx: 5, dy: 5))
            }
        case "wipe":
            ctx.fill(Path(CGRect(x: 380, y: 178, width: 100, height: 7)), with: .color(ink))
            ctx.fill(Path(CGRect(x: 466, y: 185, width: 6, height: 90)), with: .color(ink))
            if !done {
                for (x, w) in [(398.0, 14.0), (424.0, 10.0), (448.0, 16.0)] {
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: 172, width: w, height: 5)), with: .color(Color(hex: "#a16207").opacity(0.8)))
                }
            } else {
                for (i, x) in [404.0, 438.0, 462.0].enumerated() {
                    let tw = 0.5 + 0.5 * sin(t * 6 + Double(i) * 2)
                    sparkle(&ctx, CGPoint(x: x, y: 160 - Double(i % 2) * 8), 5 + 2 * tw)
                }
            }
        case "mug":
            ctx.fill(Path(CGRect(x: 420, y: 196, width: 58, height: 6)), with: .color(ink))
            ctx.fill(Path(CGRect(x: 466, y: 202, width: 6, height: 76)), with: .color(ink))
            if !done { drawMug(&ctx, at: CGPoint(x: 446, y: 182)) }
        case "clutter":
            // chair and bag; a dotted path weaves between them as the route gets planned
            var chair = Path()
            chair.addRect(CGRect(x: 410, y: 236, width: 30, height: 6)); chair.addRect(CGRect(x: 434, y: 208, width: 6, height: 34))
            chair.addRect(CGRect(x: 412, y: 242, width: 4, height: 30)); chair.addRect(CGRect(x: 434, y: 242, width: 4, height: 30))
            ctx.fill(chair, with: .color(ink))
            ctx.fill(Path(roundedRect: CGRect(x: 448, y: 248, width: 26, height: 30), cornerRadius: 7), with: .color(Color(hex: "#7c3aed").opacity(0.7)))
            if frac > 0.5 || done {
                var route = Path()
                route.move(to: .init(x: 360, y: 285)); route.addCurve(to: .init(x: 476, y: 200), control1: .init(x: 450, y: 300), control2: .init(x: 400, y: 190))
                ctx.stroke(route, with: .color(done ? Theme.ok : Self.colors[.place]!), style: StrokeStyle(lineWidth: 3, dash: [5, 5], dashPhase: -t * 30))
            }
            for (i, p) in [CGPoint(x: 425, y: 220), CGPoint(x: 461, y: 258)].enumerated() where scene.on.contains(.eyes) {
                // 3D-map voxels appear once something can see
                let a = 0.35 + 0.25 * sin(t * 3 + Double(i))
                ctx.stroke(Path(CGRect(x: p.x - 22, y: p.y - 22, width: 44, height: 44)), with: .color(Self.colors[.eyes]!.opacity(a)), lineWidth: 2)
            }
        default: break
        }
    }

    private func drawTag(_ ctx: inout GraphicsContext, _ r: CGRect) {
        ctx.fill(Path(r), with: .color(.white))
        let q = r.width / 4
        ctx.fill(Path(r.insetBy(dx: q * 0.5, dy: q * 0.5)), with: .color(.black))
        ctx.fill(Path(CGRect(x: r.minX + q * 1.3, y: r.minY + q * 1.3, width: q, height: q)), with: .color(.white))
        ctx.fill(Path(CGRect(x: r.minX + q * 2.2, y: r.minY + q * 2.0, width: q * 0.8, height: q * 0.8)), with: .color(.white))
    }

    private func drawMug(_ ctx: inout GraphicsContext, at p: CGPoint) {
        ctx.fill(Path(roundedRect: CGRect(x: p.x - 9, y: p.y - 10, width: 18, height: 20), cornerRadius: 3), with: .color(Theme.red))
        ctx.stroke(Path(ellipseIn: CGRect(x: p.x + 6, y: p.y - 5, width: 9, height: 10)), with: .color(Theme.red), lineWidth: 3)
    }

    private func sparkle(_ ctx: inout GraphicsContext, _ c: CGPoint, _ r: Double) {
        var p = Path()
        p.move(to: .init(x: c.x, y: c.y - r)); p.addLine(to: .init(x: c.x, y: c.y + r))
        p.move(to: .init(x: c.x - r, y: c.y)); p.addLine(to: .init(x: c.x + r, y: c.y))
        ctx.stroke(p, with: .color(Color(hex: "#38bdf8")), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }
}

/// Blueprint grid behind the robot.
struct Grid: Shape {
    var step: CGFloat = 16
    func path(in rect: CGRect) -> Path {
        var p = Path()
        var x = rect.minX
        while x <= rect.maxX { p.move(to: .init(x: x, y: rect.minY)); p.addLine(to: .init(x: x, y: rect.maxY)); x += step }
        var y = rect.minY
        while y <= rect.maxY { p.move(to: .init(x: rect.minX, y: y)); p.addLine(to: .init(x: rect.maxX, y: y)); y += step }
        return p
    }
}
