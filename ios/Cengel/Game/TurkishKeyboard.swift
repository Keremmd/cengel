import SwiftUI

/// Oyun içi Türkçe klavye. iOS klavyesi hiç açılmaz.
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
            VStack(spacing: 7) {
                ForEach(0..<2, id: \.self) { i in
                    HStack(spacing: spacing) {
                        ForEach(rows[i], id: \.self) { ch in letterKey(ch, width: keyWidth) }
                    }
                }
                HStack(spacing: spacing) {
                    ForEach(rows[2], id: \.self) { ch in letterKey(ch, width: keyWidth) }
                    KeyButton(width: keyWidth * 2 + spacing, action: vm.backspace) {
                        Image(systemName: "delete.left").font(.system(size: 19, weight: .semibold))
                    }
                    .accessibilityLabel("Sil")
                }
                HStack(spacing: spacing) {
                    KeyButton(width: nil, fill: Theme.yellowSoft, action: vm.useHint) {
                        Label("İpucu \(vm.hintsLeft)/\(GameViewModel.maxHints)", systemImage: "lightbulb")
                            .font(Theme.serif(14, .bold))
                    }
                    .opacity(vm.hintsLeft == 0 ? 0.5 : 1)
                    KeyButton(width: nil, fill: Theme.yellowSoft, action: vm.revealLetter) {
                        Label("Harf \(vm.lettersLeft)/\(GameViewModel.maxLetters)", systemImage: "character.cursor.ibeam")
                            .font(Theme.serif(14, .bold))
                    }
                    .opacity(vm.lettersLeft == 0 ? 0.5 : 1)
                    KeyButton(width: nil, action: vm.clearWord) {
                        Label("Temizle", systemImage: "eraser")
                            .font(Theme.serif(14, .bold))
                    }
                }
            }
            .padding(.horizontal, 4)
            .frame(width: geo.size.width)
        }
        .frame(height: 4 * 44 + 3 * 7)
        .padding(.vertical, 8)
        .background(Theme.paperDeep.opacity(0.85))
        .overlay(alignment: .top) { Rectangle().fill(Theme.ink).frame(height: 1) }
    }

    private func letterKey(_ ch: Character, width: CGFloat) -> some View {
        KeyButton(width: width, action: { vm.type(ch) }) {
            Text(String(ch)).font(Theme.serif(21, .semibold))
        }
        .accessibilityLabel(String(ch))
    }
}

private struct KeyButton<Label: View>: View {
    let width: CGFloat?
    var fill: Color = Theme.ivory
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
                .foregroundStyle(Theme.ink)
                .frame(width: width, height: 44)
                .frame(maxWidth: width == nil ? .infinity : nil)
                .background(fill)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(Theme.ink.opacity(0.75), lineWidth: 0.8))
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .shadow(color: Theme.ink.opacity(0.35), radius: 0, x: 0, y: 1.5)
        }
        .buttonStyle(KeyPressStyle())
    }
}

private struct KeyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? 1.5 : 0)
            .brightness(configuration.isPressed ? -0.06 : 0)
    }
}
