import SwiftUI

/// Bölüm sonu: gazete kupürü gibi bir kart ve "ÇÖZÜLDÜ" damgası.
struct CompletionView: View {
    @ObservedObject var vm: GameViewModel
    let hasNext: Bool
    let onNext: () -> Void
    let onMenu: () -> Void

    @State private var appeared = false
    @State private var stamped = false

    var body: some View {
        ZStack {
            Theme.ink.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 12) {
                HStack {
                    Text("ÇENGEL GAZETESİ").font(Theme.condensed(11, bold: true)).tracking(2)
                    Spacer()
                    Text("ÖZEL HABER").font(Theme.typewriter(10))
                }
                .foregroundStyle(Theme.inkSoft)
                DoubleRule()
                RedTag(text: "SON DAKİKA")
                Text("Tebrikler!")
                    .font(Theme.masthead(50))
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
                }
                .padding(.vertical, 4)
                ThinRule()
                if hasNext {
                    Button(action: onNext) {
                        Label("Sonraki Bölüm", systemImage: "arrow.right")
                    }
                    .buttonStyle(PaperButtonStyle(prominent: true))
                }
                Button("Ana Menü", action: onMenu)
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
                    .opacity(stamped ? 0.85 : 0)
                    .scaleEffect(stamped ? 1 : 2.2)
                    .offset(x: 10, y: 40)
            }
            .rotationEffect(.degrees(appeared ? -0.8 : 3))
            .scaleEffect(appeared ? 1 : 0.9)
            .opacity(appeared ? 1 : 0)
            .padding(24)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { appeared = true }
            withAnimation(.easeIn(duration: 0.18).delay(0.45)) { stamped = true }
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
            Text(value).font(Theme.typewriter(16, bold: true)).monospacedDigit()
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
        .frame(height: 12)
    }
}
