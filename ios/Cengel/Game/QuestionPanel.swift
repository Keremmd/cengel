import SwiftUI

/// Ekranın üstündeki büyük soru paneli. Seçili soru hem ızgarada hem burada görünür.
struct QuestionPanel: View {
    @ObservedObject var vm: GameViewModel
    @AppStorage("textScale") private var textScale = 1.0

    var body: some View {
        let word = vm.currentWord
        let index = vm.selected
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Text("SORU \(vm.questionNumber)/\(vm.words.count)")
                Text("·")
                Image(systemName: word.isHorizontal ? "arrow.right" : "arrow.down")
                    .font(.system(size: 10, weight: .bold))
                Text("\(word.isHorizontal ? "Yatay" : "Dikey") – \(word.length) harf")
                Spacer(minLength: 4)
                if vm.solved.contains(index) {
                    Label("Çözüldü", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(Theme.solvedInk)
                } else {
                    Text("\(vm.filledCount(of: index))/\(word.length)")
                        .monospacedDigit()
                }
            }
            .font(Theme.serif(12, .bold))
            .foregroundStyle(Theme.inkSoft)

            HStack(alignment: .center, spacing: 10) {
                Button { vm.nextQuestion(-1) } label: {
                    Image(systemName: "chevron.left").font(.system(size: 15, weight: .bold))
                        .frame(width: 26, height: 44)
                }
                .accessibilityLabel("Önceki soru")

                if let emoji = word.emoji {
                    Text(emoji)
                        .font(.system(size: 50))
                        .frame(width: 74, height: 74)
                        .background(Theme.ivory)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1))
                }
                Text(word.clue)
                    .font(Theme.serif(21 * textScale, .bold))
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
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "lightbulb.fill").foregroundStyle(Theme.yellow)
                    Text(word.hint)
                        .font(Theme.serif(14 * textScale).italic())
                        .foregroundStyle(Theme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .background(Theme.ivory.opacity(0.92))
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1))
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
                    .font(Theme.serif(14, .bold))
                    .foregroundStyle(color(for: p))
                    .frame(width: 22, height: 24)
                    .background(p == vm.cursor && !vm.solved.contains(index) ? Theme.cursor : Theme.paper)
                    .overlay(Rectangle().stroke(Theme.ink.opacity(0.7), lineWidth: 0.75))
            }
        }
    }

    private func color(for p: Pos) -> Color {
        if vm.wrongCells.contains(p) { return Theme.wrongInk }
        if vm.solvedCells.contains(p) { return Theme.solvedInk }
        if vm.revealed.contains(p) { return Theme.reveal }
        return Theme.ink
    }
}

/// "Doğru!", "1 harf yanlış!" gibi bildirimler: lastik damga görünümünde.
struct ToastStamp: View {
    let toast: Toast

    var body: some View {
        Text(toast.text)
            .font(Theme.serif(16, .heavy))
            .textCase(.uppercase)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .overlay(RoundedRectangle(cornerRadius: 3).stroke(color, lineWidth: 2))
            .background(Theme.ivory.opacity(0.9))
            .rotationEffect(.degrees(-4))
            .accessibilityAddTraits(.updatesFrequently)
    }

    private var color: Color {
        switch toast.style {
        case .success: return Theme.solvedInk
        case .warning: return Color(red: 0.75, green: 0.42, blue: 0.05)
        case .error: return Theme.stamp
        case .info: return Theme.inkSoft
        }
    }
}
