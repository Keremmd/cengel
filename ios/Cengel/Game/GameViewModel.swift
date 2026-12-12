import Foundation
import SwiftUI

struct Toast: Equatable, Identifiable {
    enum Style { case success, warning, error, info }
    let id = UUID()
    let text: String
    let style: Style
}

enum LetterStyle {
    case normal, highlighted, cursor, solved, wrong, wrongWord
}

@MainActor
final class GameViewModel: ObservableObject {
    static let maxHints = 3
    static let maxLetters = 3
    /// Rastgele harf ipucu: bölüm başına 1 hak, ızgaranın rastgele yerlerinde bu kadar harf açar.
    static let maxScatter = 1
    static let scatterCount = 4

    let ref: PuzzleRef
    let level: Level
    let grid: PuzzleGrid
    let readOnly: Bool
    private let store: ProgressStore

    @Published private(set) var letters: [Pos: Character] = [:]
    @Published private(set) var solved: Set<Int> = []
    @Published private(set) var solvedCells: Set<Pos> = []
    @Published private(set) var revealed: Set<Pos> = []
    @Published private(set) var hinted: Set<Int> = []
    @Published private(set) var wrongCells: Set<Pos> = []
    @Published private(set) var wrongWord: Int?
    @Published private(set) var selected: Int = 0
    @Published private(set) var cursor: Pos
    @Published private(set) var hintsUsed = 0
    @Published private(set) var lettersUsed = 0
    @Published private(set) var scatterUsed = 0
    @Published private(set) var elapsed: Double = 0
    @Published private(set) var toast: Toast?
    @Published private(set) var isComplete = false
    @Published private(set) var shake = 0
    @Published var isPaused = false

    var sceneActive = true
    private var timerTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?

    init(ref: PuzzleRef, level: Level, store: ProgressStore, readOnly: Bool = false) {
        self.ref = ref
        self.level = level
        self.store = store
        self.readOnly = readOnly
        self.grid = PuzzleGrid(level: level)
        self.cursor = level.words.first?.start ?? Pos(r: 0, c: 0)

        if readOnly {
            letters = grid.answerAt
            solved = Set(level.words.indices)
            solvedCells = Set(grid.answerAt.keys)
        } else if let saved = store.state(for: ref) {
            restore(saved)
        }
        if !readOnly {
            let first = firstUnsolved(after: -1) ?? 0
            select(word: solved.contains(selected) ? first : selected)
        }
    }

    // MARK: Hesaplanan değerler

    var words: [Word] { level.words }
    var currentWord: Word { words[selected] }
    var hintsLeft: Int { Self.maxHints - hintsUsed }
    var lettersLeft: Int { Self.maxLetters - lettersUsed }
    var scatterLeft: Int { Self.maxScatter - scatterUsed }
    var solvedCount: Int { solved.count }
    var currentIsSolved: Bool { solved.contains(selected) }

    /// Seçili sorunun okuma sırasındaki numarası (1'den başlar).
    var questionNumber: Int { selected + 1 }

    func filledCount(of index: Int) -> Int {
        grid.wordCells[index].filter { letters[$0] != nil }.count
    }

    func style(at p: Pos) -> LetterStyle {
        if solvedCells.contains(p) { return .solved }
        if wrongCells.contains(p) { return .wrong }
        if readOnly { return .normal }
        if p == cursor { return .cursor }
        if let w = wrongWord, grid.wordCells[w].contains(p) { return .wrongWord }
        if grid.wordCells[selected].contains(p) { return .highlighted }
        return .normal
    }

    func isLocked(_ p: Pos) -> Bool { solvedCells.contains(p) || revealed.contains(p) }

    // MARK: Seçim

    func tapCell(_ p: Pos) {
        guard !readOnly, !isComplete else { return }
        guard let list = grid.wordsAt[p], !list.isEmpty else { return }
        Feedback.shared.tap()
        if list.contains(selected) {
            if p == cursor, list.count > 1, let other = list.first(where: { $0 != selected }) {
                select(word: other, at: p)
            } else {
                cursor = p
            }
        } else {
            let sameDirection = list.first { words[$0].direction == currentWord.direction }
            select(word: sameDirection ?? list[0], at: p)
        }
        persist()
    }

    func tapClue(_ index: Int) {
        guard !readOnly, !isComplete else { return }
        Feedback.shared.tap()
        select(word: index)
        persist()
    }

    func select(word index: Int, at p: Pos? = nil) {
        guard words.indices.contains(index) else { return }
        selected = index
        if let p, grid.wordCells[index].contains(p) {
            cursor = p
        } else {
            cursor = firstEmpty(in: index) ?? grid.wordCells[index][0]
        }
    }

    func nextQuestion(_ step: Int = 1) {
        guard !readOnly, !words.isEmpty else { return }
        let n = words.count
        var i = selected
        for _ in 0..<n {
            i = (i + step + n) % n
            if !solved.contains(i) || solved.count == n {
                select(word: i)
                Feedback.shared.tap()
                persist()
                return
            }
        }
    }

    private func firstEmpty(in index: Int) -> Pos? {
        grid.wordCells[index].first { letters[$0] == nil && !isLocked($0) }
    }

    private func firstUnsolved(after index: Int) -> Int? {
        let n = words.count
        guard n > 0 else { return nil }
        for k in 1...n {
            let i = (index + k + n) % n
            if !solved.contains(i) { return i }
        }
        return nil
    }

    // MARK: Klavye

    func type(_ letter: Character) {
        guard !readOnly, !isComplete, !isPaused else { return }
        let cells = grid.wordCells[selected]
        guard !currentIsSolved else {
            showToast("Bu soru çözüldü", .info)
            return
        }
        var target = cursor
        if !cells.contains(target) || isLocked(target) {
            guard let next = nextEditable(from: cells.firstIndex(of: target) ?? -1, in: cells) else { return }
            target = next
        }
        letters[target] = letter
        wrongCells.remove(target)
        wrongWord = nil
        Feedback.shared.key()

        if cells.allSatisfy({ letters[$0] != nil }) {
            cursor = target
            evaluate(selected)
        } else {
            let idx = cells.firstIndex(of: target) ?? 0
            let afterEmpty = cells[(idx + 1)...].first { letters[$0] == nil && !isLocked($0) }
            cursor = afterEmpty ?? firstEmpty(in: selected) ?? target
        }
        persist()
    }

    func backspace() {
        guard !readOnly, !isComplete, !isPaused, !currentIsSolved else { return }
        let cells = grid.wordCells[selected]
        Feedback.shared.key()
        if cells.contains(cursor), !isLocked(cursor), letters[cursor] != nil {
            letters[cursor] = nil
            wrongCells.remove(cursor)
        } else {
            let idx = cells.firstIndex(of: cursor) ?? cells.count
            if let prev = cells[..<idx].last(where: { !isLocked($0) }) {
                letters[prev] = nil
                wrongCells.remove(prev)
                cursor = prev
            }
        }
        wrongWord = nil
        persist()
    }

    func clearWord() {
        guard !readOnly, !isComplete, !isPaused, !currentIsSolved else { return }
        for p in grid.wordCells[selected] where !isLocked(p) {
            letters[p] = nil
            wrongCells.remove(p)
        }
        wrongWord = nil
        cursor = firstEmpty(in: selected) ?? grid.wordCells[selected][0]
        Feedback.shared.tap()
        persist()
    }

    private func nextEditable(from index: Int, in cells: [Pos]) -> Pos? {
        let start = max(index + 1, 0)
        if start < cells.count, let p = cells[start...].first(where: { !isLocked($0) }) { return p }
        return cells.first { !isLocked($0) }
    }

    // MARK: Denetim

    private func evaluate(_ index: Int) {
        let cells = grid.wordCells[index]
        let word = words[index]
        let wrong = cells.enumerated().filter { letters[$0.element] != word.letters[$0.offset] }.map(\.element)
        switch wrong.count {
        case 0:
            markSolved(index)
        case 1:
            wrongCells = Set(wrong)
            wrongWord = nil
            cursor = wrong[0]
            shake += 1
            showToast("1 harf yanlış!", .warning)
            Feedback.shared.wrong()
        default:
            wrongCells = []
            wrongWord = index
            shake += 1
            showToast("Yanlış cevap!", .error)
            Feedback.shared.wrong()
        }
    }

    private func isCorrectlyFilled(_ index: Int) -> Bool {
        let word = words[index]
        return grid.wordCells[index].enumerated().allSatisfy { letters[$0.element] == word.letters[$0.offset] }
    }

    private func markSolved(_ index: Int, silent: Bool = false) {
        guard !solved.contains(index) else { return }
        solved.insert(index)
        solvedCells.formUnion(grid.wordCells[index])
        wrongCells.subtract(grid.wordCells[index])
        if wrongWord == index { wrongWord = nil }

        // Kesişen sorular da bu harflerle tamamlanmış ve doğruysa onları da işaretle.
        for p in grid.wordCells[index] {
            for other in grid.wordsAt[p] ?? [] where !solved.contains(other) && isCorrectlyFilled(other) {
                markSolved(other, silent: true)
            }
        }
        guard !silent else { return }

        if solved.count == words.count {
            finish()
        } else {
            showToast("Doğru!", .success)
            Feedback.shared.correct()
            if let next = firstUnsolved(after: index) {
                select(word: next)
            }
        }
    }

    private func finish() {
        isComplete = true
        stopTimer()
        Feedback.shared.levelComplete()
        let record = CompletionRecord(time: elapsed, hints: hintsUsed, letters: lettersUsed,
                                      questions: words.count, date: Date())
        store.complete(ref, record: record)
    }

    // MARK: İpucu ve harf açma

    func useHint() {
        guard !readOnly, !isComplete, !isPaused else { return }
        if currentIsSolved {
            showToast("Bu soru zaten çözüldü", .info)
            return
        }
        if hinted.contains(selected) {
            showToast("İpucu panelde gösteriliyor", .info)
            return
        }
        guard hintsLeft > 0 else {
            showToast("Bu bölümde ipucu hakkınız kalmadı", .warning)
            return
        }
        hinted.insert(selected)
        hintsUsed += 1
        Feedback.shared.tap()
        persist()
    }

    func revealLetter() {
        guard !readOnly, !isComplete, !isPaused else { return }
        if currentIsSolved {
            showToast("Bu soru zaten çözüldü", .info)
            return
        }
        guard lettersLeft > 0 else {
            showToast("Bu bölümde harf hakkınız kalmadı", .warning)
            return
        }
        let cells = grid.wordCells[selected]
        let word = currentWord
        func needsReveal(_ i: Int) -> Bool { !isLocked(cells[i]) && letters[cells[i]] != word.letters[i] }
        let target: Int
        if let i = cells.firstIndex(of: cursor), needsReveal(i) {
            target = i
        } else if let i = cells.indices.first(where: needsReveal) {
            target = i
        } else {
            return
        }
        let p = cells[target]
        letters[p] = word.letters[target]
        revealed.insert(p)
        wrongCells.remove(p)
        wrongWord = nil
        lettersUsed += 1
        Feedback.shared.tap()

        // Açılan harf kesişen bir soruyu da doğru biçimde tamamlamış olabilir.
        for other in grid.wordsAt[p] ?? [] where other != selected && !solved.contains(other) && isCorrectlyFilled(other) {
            markSolved(other, silent: true)
        }
        if cells.allSatisfy({ letters[$0] != nil }) {
            evaluate(selected)
        } else {
            cursor = firstEmpty(in: selected) ?? p
        }
        if !isComplete && solved.count == words.count { finish() }
        persist()
    }

    /// Izgaranın rastgele yerlerinde birkaç harf açar (bölüm başına 1 kez).
    func revealRandomLetters() {
        guard !readOnly, !isComplete, !isPaused else { return }
        guard scatterLeft > 0 else {
            showToast("Bu bölümde rastgele harf hakkınız kalmadı", .warning)
            return
        }
        let candidates = grid.answerAt.filter { p, answer in !isLocked(p) && letters[p] != answer }.map(\.key)
        guard !candidates.isEmpty else {
            showToast("Açılacak harf kalmadı", .info)
            return
        }
        let picks = Array(candidates.shuffled().prefix(Self.scatterCount))
        for p in picks {
            letters[p] = grid.answerAt[p]
            revealed.insert(p)
            wrongCells.remove(p)
        }
        wrongWord = nil
        scatterUsed += 1
        Feedback.shared.tap()

        // Açılan harfler bazı soruları doğru biçimde tamamlamış olabilir.
        let affected = Set(picks.flatMap { grid.wordsAt[$0] ?? [] })
        for w in affected where !solved.contains(w) && isCorrectlyFilled(w) {
            markSolved(w, silent: true)
        }
        if solved.count == words.count {
            finish()
        } else {
            if solved.contains(selected), let next = firstUnsolved(after: selected) {
                select(word: next)
            } else if isLocked(cursor) {
                cursor = firstEmpty(in: selected) ?? cursor
            }
            showToast("\(picks.count) harf açıldı", .info)
        }
        persist()
    }

    // MARK: Bildirim

    func showToast(_ text: String, _ style: Toast.Style) {
        let t = Toast(text: text, style: style)
        withAnimation(.easeOut(duration: 0.15)) { toast = t }
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.25)) {
                if self?.toast?.id == t.id { self?.toast = nil }
            }
        }
    }

    // MARK: Zaman

    func startTimer() {
        guard !readOnly, !isComplete, timerTask == nil else { return }
        timerTask = Task { [weak self] in
            var ticks = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self, !Task.isCancelled else { return }
                if self.sceneActive && !self.isPaused && !self.isComplete {
                    self.elapsed += 1
                    ticks += 1
                    if ticks % 10 == 0 { self.persist() }
                }
            }
        }
    }

    func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    // MARK: Kayıt

    func restart() {
        letters = [:]
        solved = []
        solvedCells = []
        revealed = []
        hinted = []
        wrongCells = []
        wrongWord = nil
        hintsUsed = 0
        lettersUsed = 0
        scatterUsed = 0
        elapsed = 0
        isPaused = false
        select(word: 0)
        store.resetPuzzle(ref)
    }

    func persist() {
        guard !readOnly, !isComplete else { return }
        var s = PuzzleState()
        s.letters = Dictionary(uniqueKeysWithValues: letters.map { ($0.key.key, String($0.value)) })
        s.solved = Array(solved)
        s.revealed = revealed.map(\.key)
        s.hinted = Array(hinted)
        s.hintsUsed = hintsUsed
        s.lettersUsed = lettersUsed
        s.scatterUsed = scatterUsed > 0
        s.elapsed = elapsed
        s.selected = selected
        store.saveState(s, for: ref)
    }

    func flush() {
        persist()
        store.saveNow()
    }

    private func restore(_ s: PuzzleState) {
        var restored: [Pos: Character] = [:]
        for (k, v) in s.letters {
            if let p = Pos(key: k), let ch = v.first, grid.answerAt[p] != nil { restored[p] = ch }
        }
        letters = restored
        solved = Set(s.solved.filter { words.indices.contains($0) })
        solvedCells = Set(solved.flatMap { grid.wordCells[$0] })
        revealed = Set(s.revealed.compactMap(Pos.init(key:)))
        hinted = Set(s.hinted)
        hintsUsed = min(s.hintsUsed, Self.maxHints)
        lettersUsed = min(s.lettersUsed, Self.maxLetters)
        scatterUsed = s.scatterUsed == true ? 1 : 0
        elapsed = s.elapsed
        if words.indices.contains(s.selected) { selected = s.selected }
    }
}
