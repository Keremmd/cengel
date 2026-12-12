import SwiftUI

/// Oyun içi Türkçe klavye. Tuşlar bulmaca kutularıyla aynı dilde: basılı kâğıt kutucuklar.
/// Sık basılan bir yüzey olduğu için animasyon yok; basınca anında içe çöker.
struct TurkishKeyboard: View {
    @ObservedObject var vm: GameViewModel

    private let rows: [[Character]] = [
        ["E", "R", "T", "Y", "U", "I", "O", "P", "Ğ", "Ü"],
        ["A", "S", "D", "F", "G", "H", "J", "K", "L", "Ş", "İ"],
        ["Z", "C", "V", "B", "N", "M", "Ö", "Ç"],
    ]

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 4
            let keyWidth = floor((geo.size.width - 8 - spacing * 10) / 11)
            VStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { i in
                    HStack(spacing: spacing) {
                        ForEach(rows[i], id: \.self) { ch in letterKey(ch, width: keyWidth) }
                    }
                }
                HStack(spacing: spacing) {
                    ForEach(rows[2], id: \.self) { ch in letterKey(ch, width: keyWidth) }
                    Button(action: vm.backspace) {
                        Image(systemName: "delete.left")
                            .font(.system(size: 18, weight: .semibold))
                            .frame(width: keyWidth * 2 + spacing, height: 44)
                    }
                    .buttonStyle(CellKeyStyle(fill: Theme.paperDeep))
                    .accessibilityLabel("Sil")
                }
                HStack(spacing: 6) {
                    actionKey("İpucu", count: vm.hintsLeft, icon: "lightbulb", spot: true, action: vm.useHint)
                    actionKey("Harf Aç", count: vm.lettersLeft, icon: "character.cursor.ibeam", spot: false, action: vm.revealLetter)
                    actionKey("Temizle", count: nil, icon: "eraser", spot: false, action: vm.clearWord)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 4)
            .frame(width: geo.size.width)
        }
        .frame(height: 3 * 44 + 44 + 3 * 6 + 4)
        .padding(.top, 9)
        .padding(.bottom, 6)
        .background(Theme.paperDeep)
        .overlay(alignment: .top) { DoubleRule() }
    }

    private func letterKey(_ ch: Character, width: CGFloat) -> some View {
        Button { vm.type(ch) } label: {
            Text(String(ch))
                .font(Theme.labelFixed(min(width * 0.72, 24), bold: true))
                .frame(width: width, height: 44)
        }
        .buttonStyle(CellKeyStyle(fill: Theme.ivory))
        .accessibilityLabel(String(ch))
    }

    private func actionKey(_ title: String, count: Int?, icon: String, spot: Bool,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 14, weight: .semibold))
                Text(title).font(Theme.labelFixed(18, bold: true))
                if let count {
                    Text("\(count)")
                        .font(Theme.labelFixed(15, bold: true))
                        .foregroundStyle(spot ? Theme.spot : Theme.paper)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(spot ? Theme.onSpot : Theme.ink))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
        }
        .buttonStyle(CellKeyStyle(fill: spot ? Theme.spot : Theme.ivory, foreground: spot ? Theme.onSpot : Theme.ink))
        .disabled(count == 0)
        .opacity(count == 0 ? 0.45 : 1)
        .accessibilityLabel(count.map { "\(title), \($0) hak kaldı" } ?? title)
    }
}

/// Kutucuk tuş: ince mürekkep çerçeve; basıldığı an kalem mavisi açığına döner (animasyonsuz).
private struct CellKeyStyle: ButtonStyle {
    var fill: Color
    var foreground: Color = Theme.ink

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground)
            .background(configuration.isPressed ? Theme.cursor : fill)
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: configuration.isPressed ? 1.6 : 1))
    }
}
