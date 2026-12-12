import SwiftUI

/// Oyun içi Türkçe klavye: eski daktilo tuşları. iOS klavyesi hiç açılmaz.
struct TurkishKeyboard: View {
    @ObservedObject var vm: GameViewModel

    private let rows: [[Character]] = [
        ["E", "R", "T", "Y", "U", "I", "O", "P", "Ğ", "Ü"],
        ["A", "S", "D", "F", "G", "H", "J", "K", "L", "Ş", "İ"],
        ["Z", "C", "V", "B", "N", "M", "Ö", "Ç"],
    ]

    var body: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 3
            let keyWidth = floor((geo.size.width - 8 - spacing * 10) / 11)
            VStack(spacing: 5) {
                ForEach(0..<2, id: \.self) { i in
                    HStack(spacing: spacing) {
                        ForEach(rows[i], id: \.self) { ch in letterKey(ch, width: keyWidth) }
                    }
                }
                HStack(spacing: spacing) {
                    ForEach(rows[2], id: \.self) { ch in letterKey(ch, width: keyWidth) }
                    Button(action: vm.backspace) {
                        TypewriterKey(shape: .bar) {
                            Image(systemName: "delete.left").font(.system(size: 17, weight: .semibold))
                        }
                        .frame(width: keyWidth * 2 + spacing, height: 44)
                    }
                    .buttonStyle(KeyPressStyle())
                    .accessibilityLabel("Sil")
                }
                HStack(spacing: 8) {
                    actionKey("İPUCU", count: vm.hintsLeft, icon: "lightbulb", red: true, action: vm.useHint)
                    actionKey("HARF", count: vm.lettersLeft, icon: "character.cursor.ibeam", red: false, action: vm.revealLetter)
                    actionKey("TEMİZLE", count: nil, icon: "eraser", red: false, action: vm.clearWord)
                }
                .padding(.top, 4)
                .padding(.horizontal, 2)
            }
            .padding(.horizontal, 4)
            .frame(width: geo.size.width)
        }
        .frame(height: 3 * 44 + 42 + 3 * 5 + 4)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(Theme.paperDeep.opacity(0.9))
        .overlay(alignment: .top) {
            VStack(spacing: 2) {
                Rectangle().fill(Theme.ink).frame(height: 0.8)
                Rectangle().fill(Theme.ink).frame(height: 2)
            }
        }
    }

    private func letterKey(_ ch: Character, width: CGFloat) -> some View {
        Button { vm.type(ch) } label: {
            TypewriterKey(shape: .round) {
                Text(String(ch)).font(Theme.serif(min(width * 0.56, 19), .bold))
            }
            .frame(width: width, height: 44)
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(String(ch))
    }

    private func actionKey(_ title: String, count: Int?, icon: String, red: Bool,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold))
                Text(title).font(Theme.condensed(15, bold: true)).tracking(0.8)
                if let count {
                    Text("\(count)")
                        .font(Theme.condensed(14, bold: true))
                        .foregroundColor(red ? Theme.red : Theme.ink)
                        .frame(width: 19, height: 19)
                        .background(Circle().fill(Theme.ivory))
                }
            }
            .foregroundStyle(Theme.ivory)
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .background(red ? Theme.red : Theme.block)
            .overlay(Rectangle().stroke(Theme.ivory.opacity(0.35), lineWidth: 0.7).padding(2.5))
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1))
            .background(Rectangle().fill(Theme.ink.opacity(0.4)).offset(y: 2))
            .opacity(count == 0 ? 0.45 : 1)
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(count.map { "\(title.capitalized), \($0) hak" } ?? title.capitalized)
    }
}

/// Daktilo tuşu: metal halka içinde siyah tuş başlığı, açık renk harf.
private struct TypewriterKey<Label: View>: View {
    enum KeyShape { case round, bar }
    let shape: KeyShape
    @ViewBuilder let label: () -> Label

    private static var rim: LinearGradient {
        LinearGradient(colors: [Color(red: 0.86, green: 0.83, blue: 0.76), Color(red: 0.52, green: 0.49, blue: 0.44)],
                       startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        GeometryReader { geo in
            let d = min(geo.size.width, geo.size.height - 4)
            ZStack {
                switch shape {
                case .round:
                    ZStack {
                        Circle().fill(Theme.ink.opacity(0.45)).offset(y: 2)
                        Circle().fill(Self.rim)
                        Circle().fill(Theme.block).padding(2.2)
                        Circle().stroke(Theme.ivory.opacity(0.18), lineWidth: 0.7).padding(4)
                        label().foregroundStyle(Theme.ivory)
                    }
                    .frame(width: d, height: d)
                case .bar:
                    let r = (geo.size.height - 4) / 2
                    ZStack {
                        RoundedRectangle(cornerRadius: r).fill(Theme.ink.opacity(0.45)).offset(y: 2)
                        RoundedRectangle(cornerRadius: r).fill(Self.rim)
                        RoundedRectangle(cornerRadius: r - 2).fill(Theme.block).padding(2.2)
                        label().foregroundStyle(Theme.ivory)
                    }
                    .frame(height: geo.size.height - 4)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .contentShape(Rectangle())
    }
}

private struct KeyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? 1.5 : 0)
            .brightness(configuration.isPressed ? 0.08 : 0)
    }
}
