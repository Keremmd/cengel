import SwiftUI
import UIKit
import CoreText

// MARK: - Dünya: iki renkli Cumartesi bulmaca eki
//
// Matbaa katmanı: gri gazete kâğıdı, siyah mürekkep ve tramlı spot sarı.
// Kalem katmanı: oyuncunun mavi tükenmezi; kırmızı yalnızca düzeltme ve damga için.
// Karanlık görünüm "gece baskısı": kâğıt mürekkebe, mürekkep kâğıda döner.

enum Theme {
    // Kâğıt
    static let paper = Color(light: 0xE6E2D6, dark: 0x1B1A17)       // gazete kâğıdı (zemin)
    static let paperDeep = Color(light: 0xD9D4C5, dark: 0x24221E)   // klavye, alt zemin
    static let ivory = Color(light: 0xF3F0E7, dark: 0x2A2824)       // cevap kutusu, kart yüzü
    static let block = Color(light: 0x1C1B19, dark: 0x0B0B0A)       // kapalı kare

    // Matbaa mürekkepleri
    static let ink = Color(light: 0x1C1B19, dark: 0xECE7DA)
    static let inkSoft = Color(light: 0x56534C, dark: 0xA9A397)
    static let rule = Color(light: 0x2B2925, dark: 0xCDC7B9)
    static let spot = Color(light: 0xF0BE2C, dark: 0xE2B12A)        // spot sarı
    static let onSpot = Color(light: 0x1C1B19, dark: 0x1C1B19)      // sarı üstündeki yazı

    // Kalem katmanı
    static let pen = Color(light: 0x22408F, dark: 0x9DB4F2)         // mavi tükenmez
    static let red = Color(light: 0xBE3128, dark: 0xF08A7F)         // düzeltme kırmızısı

    // Durumlar
    static let select = Color(light: 0xDCE0E8, dark: 0x2B3348)      // seçili kelime: kalem mavisi açığı
    static let cursor = Color(light: 0xC3CCE2, dark: 0x3B4870)      // imleç
    static let solved = Color(light: 0xD5E0C3, dark: 0x2D3A25)
    static let solvedInk = Color(light: 0x2C5A22, dark: 0xA9D394)
    static let wrong = Color(light: 0xF0CDC5, dark: 0x4A2420)
    static let wrongInk = red
    static let reveal = ink   // açılan harfler matbaa siyahıyla basılır
    static let stamp = red

    // Eski adlar (geçiş)
    static let clue = paper
    static let yellow = spot
    static let yellowSoft = select
    static let ochre = spot
    static let redSoft = wrong

    // MARK: Yazı tipleri (uygulamaya gömülü, SIL Open Font License)
    // Ölçekli olanlar Dynamic Type'a uyar; ızgara gibi sabit geometriler `fixed` kullanır.

    /// Manşet: Anton, gazete manşetlerinin dar ve ağır harfleri.
    static func masthead(_ size: CGFloat) -> Font { .custom("Anton-Regular", size: size, relativeTo: .largeTitle) }
    static func headline(_ size: CGFloat) -> Font { .custom("Anton-Regular", size: size, relativeTo: .title) }
    static func headlineBook(_ size: CGFloat) -> Font { .custom("NoticiaText-Regular", size: size, relativeTo: .title3) }

    /// Gövde: Noticia Text, gazeteler için çizilmiş metin harfi.
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .custom(isBold(weight) ? "NoticiaText-Bold" : "NoticiaText-Regular", size: size, relativeTo: .body)
    }
    static func serifItalic(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom("NoticiaText-Italic", size: size, relativeTo: .body)
    }

    /// Etiket ve bulmaca soruları: Barlow Condensed.
    static func condensed(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "BarlowCondensed-Bold" : "BarlowCondensed-SemiBold", size: size, relativeTo: .subheadline)
    }

    /// Sayaç, tarih, sayılar: Courier Prime.
    static func typewriter(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "CourierPrime-Bold" : "CourierPrime-Regular", size: size, relativeTo: .footnote)
    }

    /// Oyuncunun el yazısı: Patrick Hand.
    static func pen(_ size: CGFloat) -> Font { .custom("PatrickHand-Regular", size: size, relativeTo: .body) }

    // Sabit boyutlu (ızgara, klavye)
    static func penFixed(_ size: CGFloat) -> Font { .custom("PatrickHand-Regular", fixedSize: size) }
    static func labelFixed(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "BarlowCondensed-Bold" : "BarlowCondensed-Medium", fixedSize: size)
    }
    static func textFixed(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "NoticiaText-Bold" : "NoticiaText-Regular", fixedSize: size)
    }
    static func displayFixed(_ size: CGFloat) -> Font { .custom("Anton-Regular", fixedSize: size) }

    private static func isBold(_ w: Font.Weight) -> Bool {
        w == .bold || w == .heavy || w == .black || w == .semibold
    }

    /// Gömülü fontları uygulama açılırken kaydeder.
    static func registerFonts() {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [])
            + (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: "Fonts") ?? [])
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

extension Color {
    /// Açık ve karanlık görünüm için iki değerli renk.
    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(red: CGFloat((rgb >> 16) & 0xFF) / 255,
                  green: CGFloat((rgb >> 8) & 0xFF) / 255,
                  blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
    }
}

// MARK: - Kâğıt

/// Lifli, hafif kirli gazete kâğıdı. Karanlıkta mürekkep tozu açık renkli olur.
struct PaperBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Theme.paper
            Canvas { ctx, size in
                var rng = SeededRandom(seed: 1923)
                let speck = scheme == .dark ? Color.white : Theme.ink
                let fibers = Int(size.width * size.height / 700)
                for _ in 0..<fibers {
                    let x = rng.next() * size.width
                    let y = rng.next() * size.height
                    let len = 2 + rng.next() * 8
                    let angle = rng.next() * .pi
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: y))
                    p.addLine(to: CGPoint(x: x + cos(angle) * len, y: y + sin(angle) * len))
                    ctx.stroke(p, with: .color(speck.opacity(0.025 + rng.next() * 0.035)), lineWidth: 0.5)
                }
                let dots = Int(size.width * size.height / 300)
                for _ in 0..<dots {
                    let x = rng.next() * size.width
                    let y = rng.next() * size.height
                    let d = 0.4 + rng.next() * 1.1
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                             with: .color(speck.opacity(0.02 + rng.next() * 0.04)))
                }
            }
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

/// Spot rengin tram ekranı: 45° açılı nokta ızgarası (ör. %30 sarı).
struct Halftone: View {
    var color: Color = Theme.spot
    var coverage: CGFloat = 0.3     // 0…1: noktaların kapladığı alan
    var spacing: CGFloat = 3.4

    var body: some View {
        Canvas { ctx, size in
            // Kaplama oranından nokta çapı: alan = π r² / s²
            let r = min(spacing * 0.7, sqrt(coverage * spacing * spacing / .pi))
            let diag = hypot(size.width, size.height)
            ctx.translateBy(x: size.width / 2, y: size.height / 2)
            ctx.rotate(by: .degrees(45))
            var dots = Path()
            var y = -diag / 2
            while y < diag / 2 {
                var x = -diag / 2
                while x < diag / 2 {
                    dots.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                    x += spacing
                }
                y += spacing
            }
            ctx.fill(dots, with: .color(color))
        }
        .allowsHitTesting(false)
    }
}

/// Tramlı spot sarı zemin (soru kutuları, etiketler).
struct SpotScreen: View {
    var coverage: CGFloat = 0.32
    var spacing: CGFloat = 3.4
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ZStack {
            if scheme == .dark {
                // Gece baskısı: koyu zeminde açık metnin okunması için ton kısılır
                Color(red: 0.24, green: 0.205, blue: 0.12)
                Halftone(color: Theme.spot.opacity(0.35), coverage: coverage * 0.55, spacing: spacing)
            } else {
                Theme.ivory
                Halftone(color: Theme.spot, coverage: coverage, spacing: spacing)
            }
        }
    }
}

// MARK: - Çizgiler

/// Kalın + ince çift çizgi.
struct DoubleRule: View {
    var color: Color = Theme.rule
    var body: some View {
        VStack(spacing: 2) {
            Rectangle().fill(color).frame(height: 2.4)
            Rectangle().fill(color).frame(height: 0.8)
        }
        .accessibilityHidden(true)
    }
}

struct ThinRule: View {
    var color: Color = Theme.rule
    var body: some View {
        Rectangle().fill(color).frame(height: 0.8).accessibilityHidden(true)
    }
}

/// Bölüm başlığı: siyah mürekkep şerit üstünde kâğıt rengi harfler.
struct SectionBand: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(Theme.condensed(16, bold: true))
                .tracking(1.4)
            Spacer()
            if let trailing {
                Text(trailing).font(Theme.typewriter(13)).monospacedDigit()
            }
        }
        .foregroundStyle(Theme.paper)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Theme.ink)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

typealias YellowBand = SectionBand

/// Spot sarı etiket (soru numarası gibi bilgi taşıyan küçük kutular).
struct SpotTag: View {
    let text: String
    var body: some View {
        Text(text)
            .font(Theme.condensed(14, bold: true))
            .tracking(0.8)
            .foregroundStyle(Theme.onSpot)
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(Theme.spot)
            .overlay(Rectangle().stroke(Theme.onSpot, lineWidth: 1))
    }
}

/// Geçiş için eski ad.
typealias RedTag = SpotTag

// MARK: - Düğmeler

/// Basılı kutu düğme. Öne çıkan düğme tam spot sarı; basınca anında içe çöker.
struct PaperButtonStyle: ButtonStyle {
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.headline(20))
            .tracking(0.4)
            .foregroundStyle(prominent ? Theme.onSpot : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(prominent ? Theme.spot : Theme.ivory)
            .overlay(Rectangle().stroke(prominent ? Theme.onSpot : Theme.ink, lineWidth: 0.7).padding(3))
            .overlay(Rectangle().stroke(prominent ? Theme.onSpot : Theme.ink, lineWidth: 1.6))
            .brightness(configuration.isPressed ? -0.07 : 0)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Basılınca hafifçe küçülen düz düğme (liste satırları, kutular).
struct PressDimStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Gazete kupürü: kenarları makasla kesilmiş gibi hafif tırtıklı.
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

// MARK: - Resimli sorular: gazete baskısı gibi

/// Emoji görselini iki renkli (siyah + spot sarı) tram baskı olarak çizer.
/// Emoji bir kez bit eşleme çevrilir, pikselleri örneklenir; noktalar önbellekte tutulur.
struct PrintedEmoji: View {
    let emoji: String
    let size: CGFloat
    let dot: CGFloat
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let plates = HalftonePlates.make(emoji: emoji, size: size, dot: dot, night: scheme == .dark)
        Canvas { ctx, canvasSize in
            let ox = (canvasSize.width - plates.size) / 2
            let oy = (canvasSize.height - plates.size) / 2
            ctx.translateBy(x: ox, y: oy)
            var yellow = Path()
            for d in plates.yellow { yellow.addEllipse(in: CGRect(x: d.x - d.r, y: d.y - d.r, width: d.r * 2, height: d.r * 2)) }
            ctx.fill(yellow, with: .color(Color(red: 0.94, green: 0.745, blue: 0.17)))
            var black = Path()
            for d in plates.black { black.addEllipse(in: CGRect(x: d.x - d.r, y: d.y - d.r, width: d.r * 2, height: d.r * 2)) }
            ctx.fill(black, with: .color(scheme == .dark ? Color(white: 0.93) : Color(red: 0.11, green: 0.105, blue: 0.098)))
        }
        .frame(width: plates.size, height: plates.size)
        .accessibilityLabel("Resimli soru")
    }
}

private struct HalftoneDot { let x: CGFloat; let y: CGFloat; let r: CGFloat }

private final class HalftonePlates {
    let size: CGFloat
    let black: [HalftoneDot]
    let yellow: [HalftoneDot]

    private init(size: CGFloat, black: [HalftoneDot], yellow: [HalftoneDot]) {
        self.size = size; self.black = black; self.yellow = yellow
    }

    private static let cache = NSCache<NSString, HalftonePlates>()

    static func make(emoji: String, size: CGFloat, dot: CGFloat, night: Bool) -> HalftonePlates {
        let key = "\(emoji)|\(Int(size * 10))|\(Int(dot * 100))|\(night)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let plates = render(emoji: emoji, size: size, dot: dot, night: night)
        cache.setObject(plates, forKey: key)
        return plates
    }

    private static func render(emoji: String, size: CGFloat, dot: CGFloat, night: Bool) -> HalftonePlates {
        let box = ceil(size * 1.2)
        let scale: CGFloat = 2
        let px = Int(box * scale)
        var pixels = [UInt8](repeating: 0, count: px * px * 4)
        let space = CGColorSpaceCreateDeviceRGB()
        let drawn: Bool = pixels.withUnsafeMutableBytes { buf in
            guard let ctx = CGContext(data: buf.baseAddress, width: px, height: px, bitsPerComponent: 8,
                                      bytesPerRow: px * 4, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.scaleBy(x: scale, y: -scale)
            ctx.translateBy(x: 0, y: -box)
            UIGraphicsPushContext(ctx)
            let font = UIFont.systemFont(ofSize: size)
            let text = NSAttributedString(string: emoji, attributes: [.font: font])
            let b = text.size()
            text.draw(at: CGPoint(x: (box - b.width) / 2, y: (box - b.height) / 2))
            UIGraphicsPopContext()
            return true
        }
        guard drawn else { return HalftonePlates(size: box, black: [], yellow: []) }

        // (x, y) noktasındaki ortalama renk (önceden çarpılmış alfa çözülür)
        func sample(_ x: CGFloat, _ y: CGFloat) -> (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
            let ix = Int(x * scale), iy = Int(y * scale)
            guard ix >= 0, iy >= 0, ix < px, iy < px else { return (1, 1, 1, 0) }
            let o = (iy * px + ix) * 4
            let a = CGFloat(pixels[o + 3]) / 255
            guard a > 0.01 else { return (1, 1, 1, 0) }
            return (CGFloat(pixels[o]) / 255 / a, CGFloat(pixels[o + 1]) / 255 / a, CGFloat(pixels[o + 2]) / 255 / a, a)
        }

        func plate(cell: CGFloat, angle: CGFloat, amount: (CGFloat, CGFloat, CGFloat, CGFloat) -> CGFloat) -> [HalftoneDot] {
            var dots: [HalftoneDot] = []
            let c = cos(angle), s = sin(angle)
            let half = box / 2
            let reach = box * 0.75
            var v = -reach
            while v <= reach {
                var u = -reach
                while u <= reach {
                    let x = half + u * c - v * s
                    let y = half + u * s + v * c
                    if x >= 0, y >= 0, x < box, y < box {
                        let p = sample(x, y)
                        let amt = min(max(amount(p.r, p.g, p.b, p.a), 0), 1)
                        if amt > 0.02 {
                            dots.append(HalftoneDot(x: x, y: y, r: sqrt(amt) * cell * 0.7))
                        }
                    }
                    u += cell
                }
                v += cell
            }
            return dots
        }

        let black = plate(cell: dot, angle: .pi / 4) { r, g, b, a in
            let lum = 0.299 * r + 0.587 * g + 0.114 * b
            // Gece baskısında mürekkep açık renkli: tonlar ters çevrilmesin diye açık alanlar yoğunlaşır
            let tone = night ? pow(lum, 1.1) : pow(1 - lum, 0.85)
            return max(tone * a, a * 0.14)
        }
        let yellow = plate(cell: dot * 0.92, angle: 0) { r, g, b, a in
            let chroma = max(r, g, b) - min(r, g, b)
            return (0.25 + chroma * 0.75) * a * 0.85
        }
        return HalftonePlates(size: box, black: black, yellow: yellow)
    }
}

func formatDuration(_ seconds: Double) -> String {
    let s = Int(seconds)
    if s >= 3600 {
        return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }
    return String(format: "%02d:%02d", s / 60, s % 60)
}
