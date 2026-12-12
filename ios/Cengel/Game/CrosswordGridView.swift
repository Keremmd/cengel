import SwiftUI

/// Geleneksel çengel bulmaca ızgarası: sorular ve oklar ızgaranın içinde.
struct CrosswordGridView: View {
    @ObservedObject var vm: GameViewModel
    @AppStorage("textScale") private var textScale = 1.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1
    /// Yeni çözülen kelimenin hücreleri soldan sağa (yukarıdan aşağı) sırayla boyanır.
    @State private var sweepDelay: [Pos: Double] = [:]

    var body: some View {
        GeometryReader { geo in
            // Bulmacanın tamamı ekrana sığsın: hücre boyu hem genişlikten hem yükseklikten hesaplanır.
            // Çok küçük ekranlarda okunurluk için alt sınır var; o zaman (ya da yakınlaştırınca) kaydırılır.
            let inset: CGFloat = 10
            let byWidth = (geo.size.width - inset) / CGFloat(vm.grid.width)
            let byHeight = (geo.size.height - inset) / CGFloat(vm.grid.height)
            let base = max(floor(min(byWidth, byHeight)), 28)
            let scale = min(max(zoom * pinch, 1), 2.4)
            let size = floor(base * scale)
            let overflows = size * CGFloat(vm.grid.width) + inset > geo.size.width + 0.5
                || size * CGFloat(vm.grid.height) + inset > geo.size.height + 0.5
            ScrollViewReader { proxy in
                ScrollView([.horizontal, .vertical], showsIndicators: false) {
                    grid(cell: size)
                        .padding(inset / 2)
                        .frame(minWidth: geo.size.width, minHeight: geo.size.height, alignment: .center)
                }
                .scrollBounceBehavior(.basedOnSize, axes: [.horizontal, .vertical])
                .scrollDisabled(!overflows)
                .onChange(of: vm.cursor) { _, p in
                    // Izgara zaten tamamen görünüyorsa ekranı oynatma
                    guard overflows else { return }
                    withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(p.key) }
                }
            }
            .simultaneousGesture(
                MagnificationGesture()
                    .updating($pinch) { value, state, _ in state = value }
                    .onEnded { value in zoom = min(max(zoom * value, 1), 2.4) }
            )
        }
        .onChange(of: vm.solved) { old, new in
            var delays: [Pos: Double] = [:]
            for index in new.subtracting(old) {
                for (i, p) in vm.grid.wordCells[index].enumerated() { delays[p] = Double(i) * 0.035 }
            }
            sweepDelay = delays
        }
    }

    private func grid(cell s: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<vm.grid.height, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<vm.grid.width, id: \.self) { c in
                        let p = Pos(r: r, c: c)
                        cellView(p, size: s)
                            .frame(width: s, height: s)
                            .overlay(Rectangle().stroke(Theme.rule.opacity(0.85), lineWidth: 0.6))
                            .id(p.key)
                    }
                }
            }
        }
        .overlay(ArrowLayer(vm: vm, cell: s).allowsHitTesting(false))
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 2.4))
        .padding(3)
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 0.8))
        .modifier(ShakeEffect(animatableData: CGFloat(vm.shake)))
        .animation(reduceMotion ? nil : .linear(duration: 0.3), value: vm.shake)
    }

    @ViewBuilder
    private func cellView(_ p: Pos, size s: CGFloat) -> some View {
        switch vm.grid.kinds[p.r][p.c] {
        case .letter:
            let style = vm.style(at: p)
            LetterCell(letter: vm.letters[p], style: style, revealed: vm.revealed.contains(p), size: s)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.18).delay(style == .solved ? (sweepDelay[p] ?? 0) : 0),
                           value: style)
                .contentShape(Rectangle())
                .onTapGesture { vm.tapCell(p) }
        case .clue(let list):
            VStack(spacing: 0) {
                ForEach(Array(list.enumerated()), id: \.element) { offset, index in
                    if offset > 0 { Rectangle().fill(Theme.rule.opacity(0.85)).frame(height: 0.6) }
                    ClueCell(word: vm.words[index],
                             selected: index == vm.selected && !vm.readOnly,
                             solved: vm.solved.contains(index),
                             compact: list.count > 1,
                             size: s,
                             textScale: textScale)
                        .contentShape(Rectangle())
                        .onTapGesture { vm.tapClue(index) }
                }
            }
        case .block:
            Theme.block
        }
    }
}

private struct LetterCell: View {
    let letter: Character?
    let style: LetterStyle
    let revealed: Bool
    let size: CGFloat

    var body: some View {
        ZStack {
            background
            if let letter {
                // Oyuncunun harfleri tükenmezle yazılmış, açılan harfler matbaada basılmış gibi
                Text(String(letter))
                    .font(revealed ? Theme.textFixed(size * 0.52, bold: true) : Theme.penFixed(size * 0.6))
                    .foregroundStyle(ink)
                    .minimumScaleFactor(0.5)
                    .offset(y: revealed ? 0 : size * 0.02)
            }
        }
    }

    private var background: Color {
        switch style {
        case .normal: return Theme.ivory
        case .highlighted: return Theme.select
        case .cursor: return Theme.cursor
        case .solved: return Theme.solved
        case .wrong: return Theme.wrong
        case .wrongWord: return Theme.wrong.opacity(0.6)
        }
    }

    private var ink: Color {
        switch style {
        case .solved: return revealed ? Theme.reveal : Theme.solvedInk
        case .wrong, .wrongWord: return Theme.wrongInk
        default: return revealed ? Theme.reveal : Theme.pen
        }
    }
}

private struct ClueCell: View {
    let word: Word
    let selected: Bool
    let solved: Bool
    let compact: Bool
    let size: CGFloat
    let textScale: Double

    var body: some View {
        ZStack {
            if selected {
                Theme.spot
            } else {
                SpotScreen(coverage: 0.3, spacing: max(3, size * 0.075))
            }
            if let emoji = word.emoji {
                PrintedEmoji(emoji: emoji, size: size * (compact ? 0.36 : 0.62), dot: max(1.1, size * 0.042))
            } else {
                Text(word.clue)
                    .font(Theme.labelFixed(max(size * (compact ? 0.17 : 0.2), compact ? 6.5 : 7.5) * textScale))
                    .multilineTextAlignment(.center)
                    .lineLimit(compact ? 3 : 5)
                    .minimumScaleFactor(0.45)
                    .lineSpacing(-1.5)
                    .foregroundStyle(selected ? Theme.onSpot : Theme.ink)
                    .padding(.horizontal, 2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .opacity(solved ? 0.45 : 1)
    }
}

/// Soru hücrelerinden cevaba giden okları çizer (→ ↓ ↳ ↴).
private struct ArrowLayer: View {
    @ObservedObject var vm: GameViewModel
    let cell: CGFloat

    var body: some View {
        Canvas { ctx, _ in
            for (index, word) in vm.words.enumerated() {
                let origin = CGPoint(x: CGFloat(word.col) * cell, y: CGFloat(word.row) * cell)
                let slot = slotFraction(for: index, word: word)
                let path = arrowPath(word.arrow, origin: origin, slot: slot)
                let color = index == vm.selected && !vm.readOnly ? Theme.pen : Theme.ink
                ctx.fill(path.head, with: .color(color))
                if let shaft = path.shaft {
                    ctx.stroke(shaft, with: .color(color), lineWidth: max(1, cell * 0.028))
                }
            }
        }
    }

    /// Soru hücresinde iki soru varsa okun hangi yükseklikte duracağı.
    private func slotFraction(for index: Int, word: Word) -> CGFloat {
        let p = word.cluePos
        guard p.r < vm.grid.height, p.c < vm.grid.width,
              case .clue(let list) = vm.grid.kinds[p.r][p.c], list.count > 1,
              let pos = list.firstIndex(of: index) else { return 0.5 }
        return pos == 0 ? 0.27 : 0.73
    }

    private func arrowPath(_ kind: ArrowKind, origin o: CGPoint, slot: CGFloat) -> (head: Path, shaft: Path?) {
        let s = cell
        let t = s * 0.085 // ok başı boyu
        var head = Path()
        var shaft: Path?
        switch kind {
        case .right:
            let y = o.y + s * slot
            head.move(to: CGPoint(x: o.x, y: y - t * 0.8))
            head.addLine(to: CGPoint(x: o.x + t * 1.2, y: y))
            head.addLine(to: CGPoint(x: o.x, y: y + t * 0.8))
            head.closeSubpath()
        case .down:
            let x = o.x + s * 0.5
            head.move(to: CGPoint(x: x - t * 0.8, y: o.y))
            head.addLine(to: CGPoint(x: x, y: o.y + t * 1.2))
            head.addLine(to: CGPoint(x: x + t * 0.8, y: o.y))
            head.closeSubpath()
        case .downRight:
            let x0 = o.x + s * 0.13
            let y1 = o.y + s * 0.2
            var p = Path()
            p.move(to: CGPoint(x: x0, y: o.y))
            p.addLine(to: CGPoint(x: x0, y: y1))
            p.addLine(to: CGPoint(x: x0 + s * 0.14, y: y1))
            shaft = p
            let hx = x0 + s * 0.14
            head.move(to: CGPoint(x: hx, y: y1 - t * 0.75))
            head.addLine(to: CGPoint(x: hx + t * 1.1, y: y1))
            head.addLine(to: CGPoint(x: hx, y: y1 + t * 0.75))
            head.closeSubpath()
        case .rightDown:
            let y0 = o.y + s * 0.13
            let x1 = o.x + s * 0.2
            var p = Path()
            p.move(to: CGPoint(x: o.x, y: y0))
            p.addLine(to: CGPoint(x: x1, y: y0))
            p.addLine(to: CGPoint(x: x1, y: y0 + s * 0.14))
            shaft = p
            let hy = y0 + s * 0.14
            head.move(to: CGPoint(x: x1 - t * 0.75, y: hy))
            head.addLine(to: CGPoint(x: x1, y: hy + t * 1.1))
            head.addLine(to: CGPoint(x: x1 + t * 0.75, y: hy))
            head.closeSubpath()
        }
        return (head, shaft)
    }
}

/// Yanlış cevapta ızgarayı hafifçe sallar.
struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let x = sin(animatableData * .pi * 4) * 5
        return ProjectionTransform(CGAffineTransform(translationX: x, y: 0))
    }
}
