import SwiftUI

/// Eski gazete / bulmaca dergisi renkleri ve yazı tipleri.
enum Theme {
    static let paper = Color(red: 0.961, green: 0.937, blue: 0.875)
    static let paperDeep = Color(red: 0.922, green: 0.890, blue: 0.812)
    static let ivory = Color(red: 1.0, green: 0.992, blue: 0.957)
    static let clue = Color(red: 0.925, green: 0.914, blue: 0.867)
    static let block = Color(red: 0.858, green: 0.842, blue: 0.784)
    static let ink = Color(red: 0.11, green: 0.10, blue: 0.09)
    static let inkSoft = Color(red: 0.32, green: 0.29, blue: 0.25)
    static let yellow = Color(red: 0.953, green: 0.792, blue: 0.247)
    static let yellowSoft = Color(red: 0.984, green: 0.902, blue: 0.588)
    static let select = Color(red: 0.996, green: 0.937, blue: 0.690)
    static let cursor = Color(red: 0.965, green: 0.776, blue: 0.341)
    static let solved = Color(red: 0.851, green: 0.918, blue: 0.796)
    static let solvedInk = Color(red: 0.180, green: 0.404, blue: 0.188)
    static let wrong = Color(red: 0.965, green: 0.808, blue: 0.776)
    static let wrongInk = Color(red: 0.702, green: 0.149, blue: 0.129)
    static let reveal = Color(red: 0.157, green: 0.329, blue: 0.616)
    static let stamp = Color(red: 0.733, green: 0.169, blue: 0.149)

    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func masthead(_ size: CGFloat) -> Font {
        .custom("Didot-Bold", size: size)
    }

    static func typewriter(_ size: CGFloat) -> Font {
        .custom("AmericanTypewriter", size: size)
    }
}

/// Hafif lekeli, eskimiş kâğıt dokusu.
struct PaperBackground: View {
    var body: some View {
        ZStack {
            Theme.paper
            Canvas { ctx, size in
                var rng = SeededRandom(seed: 1923)
                let count = Int(size.width * size.height / 180)
                for _ in 0..<count {
                    let x = rng.next() * size.width
                    let y = rng.next() * size.height
                    let d = 0.6 + rng.next() * 1.6
                    let alpha = 0.015 + rng.next() * 0.045
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                             with: .color(Theme.inkSoft.opacity(alpha)))
                }
                for _ in 0..<14 {
                    let x = rng.next() * size.width
                    let y = rng.next() * size.height
                    let d = 40 + rng.next() * 120
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d * 0.8)),
                             with: .color(Color.brown.opacity(0.025)))
                }
            }
            RadialGradient(colors: [.clear, Color.brown.opacity(0.13)],
                           center: .center, startRadius: 180, endRadius: 720)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &* 6364136223846793005 &+ 1442695040888963407 }
    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 33) % 1_000_000) / 1_000_000
    }
}

/// Gazete başlıklarındaki çift çizgi.
struct DoubleRule: View {
    var body: some View {
        VStack(spacing: 2) {
            Rectangle().fill(Theme.ink).frame(height: 2)
            Rectangle().fill(Theme.ink).frame(height: 0.75)
        }
    }
}

/// Bulmacadaki sarı bölüm başlığı (referans görseldeki "ÇENGEL BULMACA" şeridi).
struct YellowBand: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(Theme.serif(15, .black))
                .tracking(0.6)
            Spacer()
            if let trailing {
                Text(trailing).font(Theme.serif(13, .semibold))
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Theme.yellow)
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1))
    }
}

/// Kâğıt üstüne basılmış gibi görünen düğme.
struct PaperButtonStyle: ButtonStyle {
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.serif(18, .bold))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(prominent ? Theme.yellow : Theme.ivory)
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1.2))
            .background(Rectangle().fill(Theme.ink).offset(x: 3, y: 3))
            .offset(x: configuration.isPressed ? 2 : 0, y: configuration.isPressed ? 2 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

func formatDuration(_ seconds: Double) -> String {
    let s = Int(seconds)
    if s >= 3600 {
        return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }
    return String(format: "%02d:%02d", s / 60, s % 60)
}
