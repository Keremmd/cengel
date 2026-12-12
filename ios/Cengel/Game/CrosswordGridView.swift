import SwiftUI

/// Geleneksel çengel bulmaca ızgarası: sorular ve oklar ızgaranın içinde.
struct CrosswordGridView: View {
    @ObservedObject var vm: GameViewModel
    @AppStorage("textScale") private var textScale = 1.0
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            let columns = CGFloat(vm.grid.width)
            let fit = floor((geo.size.width - 14) / columns)
            let base = max(fit, 38)
            let scale = min(max(zoom * pinch, 1), 2.4)
            let size = floor(base * scale)
            ScrollViewReader { proxy in
                ScrollView([.horizontal, .vertical], showsIndicators: false) {
                    grid(cell: size)
                        .padding(7)
                        .frame(minWidth: geo.size.width, minHeight: geo.size.height, alignment: .top)
                }
                .onChange(of: vm.cursor) { _, p in
                    withAnimation(.easeInOut(duration: 0.2)) { proxy.scrollTo(p.key) }
                }
            }
            .simultaneousGesture(
                MagnificationGesture()
                    .updating($pinch) { value, state, _ in state = value }
                    .onEnded { value in zoom = min(max(zoom * value, 1), 2.4) }
            )
        }
    }

    private func grid(cell s: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<vm.grid.height, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<vm.grid.width, id: \.self) { c in
                        cellView(Pos(r: r, c: c), size: s)
                            .frame(width: s, height: s)
                            .overlay(Rectangle().stroke(Theme.rule.opacity(0.9), lineWidth: 0.6))
                            .id(Pos(r: r, c: c).key)
                    }
                }
            }
        }
        .overlay(ArrowLayer(vm: vm, cell: s).allowsHitTesting(false))
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 2.2))
        .padding(3)
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 0.8))
        .modifier(ShakeEffect(animatableData: CGFloat(vm.shake)))
        .animation(.linear(duration: 0.35), value: vm.shake)
    }

    @ViewBuilder
    private func cellView(_ p: Pos, size s: CGFloat) -> some View {
        switch vm.grid.kinds[p.r][p.c] {
        case .letter:
            LetterCell(letter: vm.letters[p], style: vm.style(at: p), revealed: vm.revealed.contains(p), size: s)
                .contentShape(Rectangle())
                .onTapGesture { vm.tapCell(p) }
        case .clue(let list):
            VStack(spacing: 0) {
                ForEach(Array(list.enumerated()), id: \.element) { offset, index in
                    if offset > 0 { Rectangle().fill(Theme.rule.opacity(0.8)).frame(height: 0.6) }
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
            .background(Halftone(opacity: 0.13, spacing: max(2.6, s * 0.065), dot: max(0.9, s * 0.022)))
            .background(Theme.clue)
        case .block:
            BlockCell()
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
                // Oyuncunun harfleri kalemle yazılmış, açılan harfler matbaada basılmış gibi
                Text(String(letter))
                    .font(revealed ? Theme.serif(size * 0.54, .bold) : Theme.pen(size * 0.52))
                    .foregroundStyle(ink)
                    .minimumScaleFactor(0.5)
                    .offset(y: revealed ? 0 : size * 0.03)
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
        case .wrongWord: return Theme.wrong.opacity(0.55)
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
            if selected { Theme.select.opacity(0.9) }
            if let emoji = word.emoji {
                Text(emoji)
                    .font(.system(size: size * (compact ? 0.34 : 0.56)))
                    .overlay(alignment: .bottomTrailing) {
                        if !compact {
                            Image(systemName: "photo")
                                .font(.system(size: size * 0.13))
                                .foregroundStyle(Theme.inkSoft)
                                .offset(x: size * 0.12, y: size * 0.06)
                        }
                    }
            } else {
                Text(word.clue)
                    .font(Theme.condensed(size * (compact ? 0.165 : 0.18) * textScale))
                    .multilineTextAlignment(.center)
                    .lineLimit(compact ? 3 : 5)
                    .minimumScaleFactor(0.45)
                    .lineSpacing(-1)
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .opacity(solved ? 0.5 : 1)
    }
}

private struct BlockCell: View {
    var body: some View {
        // Gazete çengelindeki siyah kare; hafif mürekkep dokusu
        ZStack {
            Theme.block
            Halftone(color: Theme.paper, opacity: 0.05, spacing: 3, dot: 0.9)
        }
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
                let color = index == vm.selected && !vm.readOnly ? Theme.red : Theme.ink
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
