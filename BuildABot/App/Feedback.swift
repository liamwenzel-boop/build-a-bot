import Foundation
import AVFoundation
#if os(iOS)
import UIKit
#endif

/// Haptics and small synthesised sounds (no audio files). Both can be switched off in Settings.
@MainActor
final class Feedback {
    static let shared = Feedback()

    enum Sound { case snap, unsnap, step, fail, win, star, tap }

    var soundOn = true
    var hapticsOn = true

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private var started = false
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!

    private init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        // (frequency Hz, duration s) notes; 0 Hz = rest
        let specs: [Sound: [(Double, Double)]] = [
            .snap: [(880, 0.035), (1320, 0.05)],
            .unsnap: [(660, 0.04), (440, 0.05)],
            .tap: [(1200, 0.025)],
            .step: [(988, 0.06)],
            .fail: [(220, 0.12), (165, 0.22)],
            .star: [(1568, 0.09)],
            .win: [(523, 0.08), (659, 0.08), (784, 0.08), (1047, 0.2)],
        ]
        for (k, notes) in specs { buffers[k] = render(notes) }
    }

    private func render(_ notes: [(Double, Double)]) -> AVAudioPCMBuffer {
        let sr = format.sampleRate
        let total = AVAudioFrameCount(notes.reduce(0) { $0 + $1.1 } * sr)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: total)!
        buf.frameLength = total
        let out = buf.floatChannelData![0]
        var i = 0
        for (f, d) in notes {
            let n = Int(d * sr)
            for j in 0..<n {
                let t = Double(j) / sr
                let env = min(1, Double(j) / 200) * exp(-4 * t / d)   // quick attack, soft decay
                // a little second harmonic makes it sound more like a plastic click than a pure beep
                let s = sin(2 * .pi * f * t) + 0.25 * sin(4 * .pi * f * t)
                out[i + j] = Float(f == 0 ? 0 : 0.22 * env * s)
            }
            i += n
        }
        return buf
    }

    func play(_ s: Sound) {
        guard soundOn, let b = buffers[s] else { return }
        if !started {
            #if os(iOS)
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
            #endif
            do { try engine.start(); started = true } catch { return }
        }
        player.scheduleBuffer(b, at: nil, options: .interrupts)
        if !player.isPlaying { player.play() }
    }

    enum Haptic { case light, medium, rigid, success, error }

    func haptic(_ h: Haptic) {
        guard hapticsOn else { return }
        #if os(iOS)
        switch h {
        case .light: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .medium: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .rigid: UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        case .success: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .error: UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        #endif
    }
}
