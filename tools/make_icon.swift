// Renders the 1024×1024 app icon: the series robot on a dark blueprint, with the Wenzel red dot.
// Run: tools/make_icon.sh  (renders, then strips the alpha channel the App Store rejects)
import AppKit

let S = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: S, pixelsHigh: S, bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let g = NSGraphicsContext.current!.cgContext
func hex(_ h: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((h >> 16) & 255) / 255, green: CGFloat((h >> 8) & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a)
}
// flip to top-left origin like the SVG
g.translateBy(x: 0, y: CGFloat(S)); g.scaleBy(x: 1, y: -1)
g.setFillColor(hex(0x0e1015)); g.fill(CGRect(x: 0, y: 0, width: S, height: S))
g.setStrokeColor(hex(0x262a33)); g.setLineWidth(3)
for i in stride(from: 0, through: S, by: 64) {
    g.move(to: CGPoint(x: i, y: 0)); g.addLine(to: CGPoint(x: i, y: S))
    g.move(to: CGPoint(x: 0, y: i)); g.addLine(to: CGPoint(x: S, y: i))
}
g.strokePath()
// robot, from the 480×300 frame, scaled and centred on x 150…430, y 62…280
let k: CGFloat = 3.0
g.translateBy(x: 512 - 290 * k, y: 512 - 171 * k); g.scaleBy(x: k, y: k)
func rr(_ r: CGRect, _ rad: CGFloat, _ c: CGColor) { g.setFillColor(c); g.addPath(CGPath(roundedRect: r, cornerWidth: rad, cornerHeight: rad, transform: nil)); g.fillPath() }
rr(CGRect(x: 150, y: 205, width: 200, height: 50), 12, hex(0x00bfa5))
rr(CGRect(x: 232, y: 190, width: 36, height: 16), 6, hex(0x00897b))
g.setFillColor(hex(0x222222)); g.fillEllipse(in: CGRect(x: 167, y: 244, width: 36, height: 36)); g.fillEllipse(in: CGRect(x: 297, y: 244, width: 36, height: 36))
g.setStrokeColor(hex(0xff4081)); g.setLineWidth(5); g.setLineCap(.round)
g.move(to: CGPoint(x: 250, y: 205)); g.addLine(to: CGPoint(x: 250, y: 110)); g.strokePath()
rr(CGRect(x: 238, y: 95, width: 24, height: 112), 6, hex(0x9aa1ad, 0.7))
rr(CGRect(x: 222, y: 128, width: 56, height: 34), 8, hex(0xff4081))
rr(CGRect(x: 208, y: 62, width: 84, height: 38), 12, hex(0x9575ff))
g.setFillColor(.white); g.fillEllipse(in: CGRect(x: 222, y: 71, width: 20, height: 20)); g.fillEllipse(in: CGRect(x: 258, y: 71, width: 20, height: 20))
g.setFillColor(hex(0x111111)); g.fillEllipse(in: CGRect(x: 228, y: 77, width: 8, height: 8)); g.fillEllipse(in: CGRect(x: 264, y: 77, width: 8, height: 8))
g.setStrokeColor(hex(0xff8a00)); g.setLineWidth(16); g.setLineJoin(.round)
g.move(to: CGPoint(x: 290, y: 150)); g.addLine(to: CGPoint(x: 360, y: 112)); g.addLine(to: CGPoint(x: 410, y: 150)); g.strokePath()
g.setLineWidth(7)
g.move(to: CGPoint(x: 410, y: 150)); g.addLine(to: CGPoint(x: 428, y: 160)); g.move(to: CGPoint(x: 410, y: 150)); g.addLine(to: CGPoint(x: 416, y: 170)); g.strokePath()
g.setFillColor(hex(0x409cff))
for (x, y, r) in [(290.0, 150.0, 10.0), (360, 112, 10), (410, 150, 8)] { g.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
// red dot
g.setFillColor(hex(0xd0021b)); g.fillEllipse(in: CGRect(x: 150, y: 40, width: 30, height: 30))
NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("wrote", CommandLine.arguments[1])
