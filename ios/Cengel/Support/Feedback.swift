import AVFoundation
import AudioToolbox
import UIKit

/// Ses ve titreşim geri bildirimi. Sesler uygulama içinde sentezlenir; dosya ya da ağ gerekmez.
@MainActor
final class Feedback {
    static let shared = Feedback()

    private var success: AVAudioPlayer?
    private var failure: AVAudioPlayer?
    private var fanfare: AVAudioPlayer?
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let notifier = UINotificationFeedbackGenerator()

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        success = Self.player([(784, 0.09), (1175, 0.22)], volume: 0.45)
        failure = Self.player([(233, 0.12), (175, 0.22)], volume: 0.4)
        fanfare = Self.player([(523, 0.11), (659, 0.11), (784, 0.11), (1047, 0.42)], volume: 0.5)
    }

    private var soundOn: Bool { UserDefaults.standard.object(forKey: "soundOn") as? Bool ?? true }
    private var hapticsOn: Bool { UserDefaults.standard.object(forKey: "hapticsOn") as? Bool ?? true }

    func key() {
        if soundOn { AudioServicesPlaySystemSound(1104) }
        if hapticsOn { light.impactOccurred(intensity: 0.6) }
    }

    func correct() {
        if soundOn { play(success) }
        if hapticsOn { notifier.notificationOccurred(.success) }
    }

    func wrong() {
        if soundOn { play(failure) }
        if hapticsOn { notifier.notificationOccurred(.error) }
    }

    func levelComplete() {
        if soundOn { play(fanfare) }
        if hapticsOn { notifier.notificationOccurred(.success) }
    }

    func tap() {
        if hapticsOn { light.impactOccurred(intensity: 0.4) }
    }

    private func play(_ player: AVAudioPlayer?) {
        player?.currentTime = 0
        player?.play()
    }

    private static func player(_ notes: [(Double, Double)], volume: Float) -> AVAudioPlayer? {
        let p = try? AVAudioPlayer(data: ToneMaker.wav(notes))
        p?.volume = volume
        p?.prepareToPlay()
        return p
    }
}

/// Kısa çan benzeri tonlardan WAV verisi üretir.
enum ToneMaker {
    static func wav(_ notes: [(Double, Double)]) -> Data {
        let rate = 44_100.0
        var samples: [Int16] = []
        for (freq, duration) in notes {
            let count = Int(rate * duration)
            for i in 0..<count {
                let t = Double(i) / rate
                let attack = min(1, t * 250)
                let envelope = attack * exp(-t * 7.5)
                let v = (sin(2 * .pi * freq * t) + 0.25 * sin(4 * .pi * freq * t) + 0.08 * sin(6 * .pi * freq * t))
                    * envelope * 0.5
                samples.append(Int16(max(-1, min(1, v)) * 32_000))
            }
        }
        var data = Data()
        func put<T>(_ value: T) { withUnsafeBytes(of: value) { data.append(contentsOf: $0) } }
        let byteCount = UInt32(samples.count * 2)
        data.append(contentsOf: Array("RIFF".utf8)); put(UInt32(36 + byteCount).littleEndian)
        data.append(contentsOf: Array("WAVE".utf8)); data.append(contentsOf: Array("fmt ".utf8))
        put(UInt32(16).littleEndian); put(UInt16(1).littleEndian); put(UInt16(1).littleEndian)
        put(UInt32(44_100).littleEndian); put(UInt32(88_200).littleEndian)
        put(UInt16(2).littleEndian); put(UInt16(16).littleEndian)
        data.append(contentsOf: Array("data".utf8)); put(byteCount.littleEndian)
        for s in samples { put(s.littleEndian) }
        return data
    }
}
