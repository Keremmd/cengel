import SwiftUI

/// Bölüm sonu: gazete kupürü gibi bir kart ve "ÇÖZÜLDÜ" damgası.
struct CompletionView: View {
    @ObservedObject var vm: GameViewModel
    let hasNext: Bool
    let onNext: () -> Void
    let onMenu: () -> Void

    @State private var appeared = false
    @State private var stamped = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Theme.ink.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 12) {
                HStack {
                    Text("ÇENGEL · BULMACA EKİ").font(Theme.condensed(13, bold: true)).tracking(1.5)
                    Spacer()
                    Text(DailyCalendar.shortTitle(DailyCalendar.key())).font(Theme.typewriter(12))
                }
                .foregroundStyle(Theme.inkSoft)
                DoubleRule()
                Text("TEBRİKLER!")
                    .font(Theme.masthead(54))
                    .padding(.top, 4)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(Theme.serifItalic(17))
                    .foregroundStyle(Theme.inkSoft)
                    .multilineTextAlignment(.center)
                ThinRule()
                VStack(spacing: 8) {
                    row("Çözülen soru", "\(vm.solvedCount)/\(vm.words.count)")
                    row("Süre", formatDuration(vm.elapsed))
                    row("Kullanılan ipucu", "\(vm.hintsUsed)/\(GameViewModel.maxHints)")
                    row("Açılan harf", "\(vm.lettersUsed)/\(GameViewModel.maxLetters)")
                    row("Rastgele harf", "\(vm.scatterUsed)/\(GameViewModel.maxScatter)")
                }
                .padding(.vertical, 4)
                ThinRule()
                if hasNext {
                    Button(action: onNext) {
                        HStack(spacing: 10) {
                            Text("SONRAKİ BÖLÜM")
                            Image(systemName: "arrow.right").font(.system(size: 16, weight: .bold))
                        }
                    }
                    .buttonStyle(PaperButtonStyle(prominent: true))
                }
                Button("ANA MENÜ", action: onMenu)
                    .buttonStyle(PaperButtonStyle(prominent: !hasNext))
            }
            .foregroundStyle(Theme.ink)
            .padding(24)
            .frame(maxWidth: 360)
            .background(Theme.ivory)
            .clipShape(ClippingShape(tooth: 4))
            .shadow(color: Theme.ink.opacity(0.35), radius: 8, x: 2, y: 5)
            .overlay(alignment: .topTrailing) {
                Text("ÇÖZÜLDÜ")
                    .font(Theme.condensed(24, bold: true))
                    .tracking(2)
                    .foregroundStyle(Theme.stamp)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.stamp, lineWidth: 3))
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(Theme.stamp.opacity(0.7), lineWidth: 1).padding(4))
                    .rotationEffect(.degrees(-14))
                    .opacity(stamped ? 0.88 : 0)
                    .scaleEffect(stamped || reduceMotion ? 1 : 1.5)
                    .offset(x: 6, y: 34)
                    .accessibilityHidden(true)
            }
            .rotationEffect(.degrees(appeared || reduceMotion ? -0.8 : 2))
            .scaleEffect(appeared || reduceMotion ? 1 : 0.95)
            .opacity(appeared ? 1 : 0)
            .padding(24)
        }
        .onAppear {
            if reduceMotion {
                withAnimation(.easeOut(duration: 0.2)) { appeared = true; stamped = true }
            } else {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { appeared = true }
                withAnimation(.spring(response: 0.26, dampingFraction: 0.62).delay(0.4)) { stamped = true }
            }
        }
    }

    private var subtitle: String {
        switch vm.ref {
        case .level(let n): return "Bölüm \(n) tamamlandı"
        case .daily(let key): return "Günün bulmacası (\(DailyCalendar.shortTitle(key))) tamamlandı"
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack(alignment: .lastTextBaseline, spacing: 4) {
            Text(title).font(Theme.serif(16))
            DottedLeader()
            Text(value).font(Theme.typewriter(17, bold: true)).monospacedDigit()
        }
    }
}

/// Gazete içindekiler sayfasındaki noktalı çizgi.
struct DottedLeader: View {
    var body: some View {
        GeometryReader { geo in
            Path { p in
                p.move(to: CGPoint(x: 0, y: geo.size.height - 3))
                p.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height - 3))
            }
            .stroke(Theme.ink.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [1.5, 3]))
        }
        .frame(minWidth: 10, maxWidth: .infinity, minHeight: 12, maxHeight: 12)
        .layoutPriority(-1)   // metinler önce yer alır; noktalar kalan boşluğu doldurur
    }
}
