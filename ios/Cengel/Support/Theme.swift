import SwiftUI

/// 1970'ler–80'ler gazete sayfası: sararmış kâğıt, siyah mürekkep, kırmızı başlık rengi,
/// tramlı gri soru kutuları ve dolma kalem mavisiyle yazılmış cevaplar.
enum Theme {
    // Kâğıt
    static let paper = Color(red: 0.925, green: 0.890, blue: 0.800)      // sararmış gazete kâğıdı
    static let paperDeep = Color(red: 0.874, green: 0.830, blue: 0.722)  // kenarları daha eski
    static let ivory = Color(red: 0.965, green: 0.945, blue: 0.886)      // cevap kutusu
    static let clue = Color(red: 0.852, green: 0.818, blue: 0.735)       // tramlı soru kutusu zemini
    static let block = Color(red: 0.145, green: 0.130, blue: 0.118)      // kapalı (siyah) kare

    // Mürekkep
    static let ink = Color(red: 0.122, green: 0.106, blue: 0.094)
    static let inkSoft = Color(red: 0.365, green: 0.322, blue: 0.278)
    static let rule = Color(red: 0.220, green: 0.196, blue: 0.172)
    static let red = Color(red: 0.663, green: 0.200, blue: 0.161)        // başlık kırmızısı
    static let redSoft = Color(red: 0.902, green: 0.784, blue: 0.733)
    static let pen = Color(red: 0.137, green: 0.227, blue: 0.447)        // dolma kalem mavisi

    // Seçim ve durumlar (soluk hardal, zeytin yeşili, kırmızı kalem)
    static let ochre = Color(red: 0.792, green: 0.627, blue: 0.267)
    static let select = Color(red: 0.925, green: 0.867, blue: 0.690)
    static let cursor = Color(red: 0.851, green: 0.737, blue: 0.459)
    static let solved = Color(red: 0.843, green: 0.863, blue: 0.753)
    static let solvedInk = Color(red: 0.204, green: 0.345, blue: 0.157)
    static let wrong = Color(red: 0.937, green: 0.812, blue: 0.769)
    static let wrongInk = red
    static let reveal = ink   // açılan harfler matbaa siyahıyla basılmış gibi
    static let stamp = red

    // Eski adlar (geçiş için)
    static let yellow = ochre
    static let yellowSoft = select

    // MARK: Yazı tipleri

    /// Gövde metni: gazete serifi.
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        switch weight {
        case .bold, .heavy, .black, .semibold:
            return .custom("Georgia-Bold", size: size)
        default:
            return .custom("Georgia", size: size)
        }
    }

    static func serifItalic(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "Georgia-BoldItalic" : "Georgia-Italic", size: size)
    }

    /// Manşet: yüksek kontrastlı Bodoni.
    static func masthead(_ size: CGFloat) -> Font {
        .custom("BodoniSvtyTwoITCTT-Bold", size: size)
    }

    static func headline(_ size: CGFloat) -> Font {
        .custom("BodoniSvtyTwoITCTT-Bold", size: size)
    }

    static func headlineBook(_ size: CGFloat) -> Font {
        .custom("BodoniSvtyTwoITCTT-Book", size: size)
    }

    /// Bulmaca soruları: dar, okunaklı gazete grotesk'i.
    static func condensed(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "AvenirNextCondensed-Bold" : "AvenirNextCondensed-DemiBold", size: size)
    }

    /// Künye, tarih, sayaç: daktilo.
    static func typewriter(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "AmericanTypewriter-Bold" : "AmericanTypewriter", size: size)
    }

    /// Oyuncunun yazdığı harfler: kalemle yazılmış gibi.
    static func pen(_ size: CGFloat) -> Font {
        .custom("Noteworthy-Bold", size: size)
    }
}

// MARK: - Kâğıt dokusu

/// Sararmış, lifli gazete kâğıdı; kenarlara doğru koyulaşan eskime.
struct PaperBackground: View {
    var body: some View {
        ZStack {
            Theme.paper
            Canvas { ctx, size in
                var rng = SeededRandom(seed: 1923)
                // kâğıt lifleri
                let fibers = Int(size.width * size.height / 900)
                for _ in 0..<fibers {
                    let x = rng.next() * size.width
                    let y = rng.next() * size.height
                    let len = 3 + rng.next() * 9
                    let angle = rng.next() * .pi
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: y))
                    p.addLine(to: CGPoint(x: x + cos(angle) * len, y: y + sin(angle) * len))
                    ctx.stroke(p, with: .color(Theme.inkSoft.opacity(0.03 + rng.next() * 0.04)), lineWidth: 0.5)
                }
                // mürekkep tozu
                let dots = Int(size.width * size.height / 260)
                for _ in 0..<dots {
                    let x = rng.next() * size.width
                    let y = rng.next() * size.height
                    let d = 0.5 + rng.next() * 1.2
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                             with: .color(Theme.ink.opacity(0.02 + rng.next() * 0.04)))
                }
                // sararma lekeleri
                for _ in 0..<10 {
                    let x = rng.next() * size.width
                    let y = rng.next() * size.height
                    let d = 60 + rng.next() * 160
                    ctx.fill(Path(ellipseIn: CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d * 0.75)),
                             with: .color(Color(red: 0.62, green: 0.48, blue: 0.22).opacity(0.035)))
                }
            }
            RadialGradient(colors: [.clear, Color(red: 0.55, green: 0.42, blue: 0.20).opacity(0.18)],
                           center: .center, startRadius: 200, endRadius: 760)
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

/// Gazete baskısındaki tram (yarım ton) noktaları.
struct Halftone: View {
    var color: Color = Theme.ink
    var opacity: Double = 0.16
    var spacing: CGFloat = 3.2
    var dot: CGFloat = 1.05

    var body: some View {
        Canvas { ctx, size in
            var y: CGFloat = spacing / 2
            var row = 0
            while y < size.height {
                var x: CGFloat = row.isMultiple(of: 2) ? spacing / 2 : spacing
                while x < size.width {
                    ctx.fill(Path(ellipseIn: CGRect(x: x - dot / 2, y: y - dot / 2, width: dot, height: dot)),
                             with: .color(color.opacity(opacity)))
                    x += spacing
                }
                y += spacing * 0.87
                row += 1
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Çizgiler

/// Gazete başlıklarındaki kalın + ince çift çizgi.
struct DoubleRule: View {
    var color: Color = Theme.rule
    var body: some View {
        VStack(spacing: 2) {
            Rectangle().fill(color).frame(height: 2.2)
            Rectangle().fill(color).frame(height: 0.8)
        }
    }
}

/// İnce tek çizgi.
struct ThinRule: View {
    var color: Color = Theme.rule
    var body: some View {
        Rectangle().fill(color).frame(height: 0.8)
    }
}

/// Bölüm başlığı: gazetedeki ters (siyah zemin, açık yazı) sayfa başlığı.
struct SectionBand: View {
    let title: String
    var trailing: String? = nil
    var color: Color = Theme.ink

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(Theme.condensed(15, bold: true))
                .tracking(1.6)
            Spacer()
            if let trailing {
                Text(trailing).font(Theme.typewriter(12))
            }
        }
        .foregroundStyle(Theme.ivory)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color)
    }
}

/// Eski ad: tüm bölüm başlıkları artık ters gazete başlığı.
typealias YellowBand = SectionBand

/// Kırmızı küçük etiket ("MANŞET", "SORU 3/15" gibi).
struct RedTag: View {
    let text: String
    var body: some View {
        Text(text)
            .font(Theme.condensed(12, bold: true))
            .tracking(1.2)
            .foregroundStyle(Theme.ivory)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Theme.red)
    }
}

// MARK: - Düğmeler

/// İlan kutusu gibi çift çerçeveli düğme; öne çıkan düğme kırmızı baskı.
struct PaperButtonStyle: ButtonStyle {
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        let fill = prominent ? Theme.red : Theme.ivory
        let fg = prominent ? Theme.ivory : Theme.ink
        return configuration.label
            .font(Theme.headline(19))
            .foregroundStyle(fg)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(fill)
            .overlay(Rectangle().stroke(prominent ? Theme.ivory.opacity(0.7) : Theme.rule, lineWidth: 0.7).padding(3))
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1.4))
            .brightness(configuration.isPressed ? -0.08 : 0)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

/// Gazete kupürü: kenarları hafif tırtıklı kesilmiş kâğıt.
struct ClippingShape: Shape {
    var tooth: CGFloat = 3

    func path(in rect: CGRect) -> Path {
        var rng = SeededRandom(seed: 77)
        var p = Path()
        let step: CGFloat = 7
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        var x = rect.minX
        while x < rect.maxX {
            x = min(x + step, rect.maxX)
            p.addLine(to: CGPoint(x: x, y: rect.minY + rng.next() * tooth))
        }
        var y = rect.minY
        while y < rect.maxY {
            y = min(y + step, rect.maxY)
            p.addLine(to: CGPoint(x: rect.maxX - rng.next() * tooth, y: y))
        }
        x = rect.maxX
        while x > rect.minX {
            x = max(x - step, rect.minX)
            p.addLine(to: CGPoint(x: x, y: rect.maxY - rng.next() * tooth))
        }
        y = rect.maxY
        while y > rect.minY {
            y = max(y - step, rect.minY)
            p.addLine(to: CGPoint(x: rect.minX + rng.next() * tooth, y: y))
        }
        p.closeSubpath()
        return p
    }
}

func formatDuration(_ seconds: Double) -> String {
    let s = Int(seconds)
    if s >= 3600 {
        return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }
    return String(format: "%02d:%02d", s / 60, s % 60)
}
