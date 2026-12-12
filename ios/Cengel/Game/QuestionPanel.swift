import SwiftUI

/// Ekranın üstündeki büyük soru paneli. Seçili soru hem ızgarada hem burada görünür.
struct QuestionPanel: View {
    @ObservedObject var vm: GameViewModel
    @AppStorage("textScale") private var textScale = 1.0

    var body: some View {
        let word = vm.currentWord
        let index = vm.selected
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                RedTag(text: "SORU \(vm.questionNumber)/\(vm.words.count)")
                Image(systemName: word.isHorizontal ? "arrow.right" : "arrow.down")
                    .font(.system(size: 10, weight: .heavy))
                Text("\(word.isHorizontal ? "YATAY" : "DİKEY") · \(word.length) HARF")
                    .tracking(1)
                Spacer(minLength: 4)
                if vm.solved.contains(index) {
                    Label("ÇÖZÜLDÜ", systemImage: "checkmark")
                        .foregroundStyle(Theme.solvedInk)
                } else {
                    Text("\(vm.filledCount(of: index))/\(word.length)")
                        .font(Theme.typewriter(13))
                        .monospacedDigit()
                }
            }
            .font(Theme.condensed(13, bold: true))
            .foregroundStyle(Theme.inkSoft)

            HStack(alignment: .center, spacing: 10) {
                Button { vm.nextQuestion(-1) } label: {
                    Image(systemName: "chevron.left").font(.system(size: 15, weight: .bold))
                        .frame(width: 26, height: 44)
                }
                .accessibilityLabel("Önceki soru")

                if let emoji = word.emoji {
                    Text(emoji)
                        .font(.system(size: 46))
                        .saturation(0.75)
                        .frame(width: 70, height: 70)
                        .background(Theme.paper)
                        .overlay(Rectangle().stroke(Theme.rule, lineWidth: 0.6).padding(3))
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1.2))
                }
                Text(word.clue)
                    .font(Theme.headline(24 * textScale))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)

                Button { vm.nextQuestion(1) } label: {
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold))
                        .frame(width: 26, height: 44)
                }
                .accessibilityLabel("Sonraki soru")
            }
            .foregroundStyle(Theme.ink)

            AnswerProgress(vm: vm, index: index)

            if vm.hinted.contains(index) && !vm.solved.contains(index) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("İPUCU")
                        .font(Theme.condensed(12, bold: true))
                        .tracking(1)
                        .foregroundStyle(Theme.red)
                    Text(word.hint)
                        .font(Theme.serifItalic(15 * textScale))
                        .foregroundStyle(Theme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .background(Theme.ivory.opacity(0.75))
        .overlay(Rectangle().stroke(Theme.rule, lineWidth: 0.6).padding(3))
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1.4))
        .overlay(alignment: .bottomTrailing) {
            if let toast = vm.toast {
                ToastStamp(toast: toast)
                    .padding(8)
                    .transition(.scale(scale: 1.4).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: vm.hinted)
        .accessibilityElement(children: .contain)
    }
}

/// Seçili cevabın harf kutucukları.
private struct AnswerProgress: View {
    @ObservedObject var vm: GameViewModel
    let index: Int

    var body: some View {
        let cells = vm.grid.wordCells[index]
        HStack(spacing: 3) {
            ForEach(Array(cells.enumerated()), id: \.offset) { _, p in
                let ch = vm.letters[p].map(String.init) ?? ""
                Text(ch)
                    .font(vm.revealed.contains(p) ? Theme.serif(14, .bold) : Theme.pen(14))
                    .foregroundStyle(color(for: p))
                    .frame(width: 22, height: 24)
                    .background(p == vm.cursor && !vm.solved.contains(index) ? Theme.cursor : Theme.paper)
                    .overlay(Rectangle().stroke(Theme.rule.opacity(0.8), lineWidth: 0.75))
            }
        }
    }

    private func color(for p: Pos) -> Color {
        if vm.wrongCells.contains(p) { return Theme.wrongInk }
        if vm.solvedCells.contains(p) { return Theme.solvedInk }
        if vm.revealed.contains(p) { return Theme.reveal }
        return Theme.pen
    }
}

/// "Doğru!", "1 harf yanlış!" gibi bildirimler: lastik damga görünümünde.
struct ToastStamp: View {
    let toast: Toast

    var body: some View {
        Text(toast.text.uppercased(with: Locale(identifier: "tr_TR")))
            .font(Theme.condensed(17, bold: true))
            .tracking(1)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .overlay(RoundedRectangle(cornerRadius: 3).stroke(color, lineWidth: 2.2).padding(-1))
            .overlay(RoundedRectangle(cornerRadius: 2).stroke(color.opacity(0.7), lineWidth: 0.8).padding(2))
            .background(Theme.ivory.opacity(0.92))
            .opacity(0.92)
            .rotationEffect(.degrees(-5))
            .accessibilityAddTraits(.updatesFrequently)
    }

    private var color: Color {
        switch toast.style {
        case .success: return Theme.solvedInk
        case .warning: return Color(red: 0.66, green: 0.40, blue: 0.10)
        case .error: return Theme.stamp
        case .info: return Theme.inkSoft
        }
    }
}
