import Foundation

/// Soru hücresindeki okun yönü.
/// right: sağdaki hücreden başlayıp sağa; down: alttaki hücreden başlayıp aşağı;
/// downRight (↳): alttaki hücreden başlayıp sağa; rightDown (↴): sağdaki hücreden başlayıp aşağı.
enum ArrowKind: Int, Codable {
    case right = 0, down = 1, downRight = 2, rightDown = 3

    /// Aynı hücrede iki soru varsa üstte gösterilecek olanlar önce gelir.
    var stackOrder: Int {
        switch self {
        case .right: return 0
        case .rightDown: return 1
        case .down: return 2
        case .downRight: return 3
        }
    }
}

struct Pos: Hashable, Codable {
    var r: Int
    var c: Int

    var key: String { "\(r),\(c)" }

    init(r: Int, c: Int) {
        self.r = r
        self.c = c
    }

    init?(key: String) {
        let parts = key.split(separator: ",").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        self.init(r: parts[0], c: parts[1])
    }
}

struct Word: Codable, Hashable {
    let answer: String
    let clue: String
    let hint: String
    let category: String
    let emoji: String?
    let row: Int
    let col: Int
    let direction: Int
    let clueRow: Int
    let clueCol: Int
    let arrowRaw: Int

    enum CodingKeys: String, CodingKey {
        case answer = "a", clue = "q", hint = "i", category = "g", emoji = "e"
        case row = "r", col = "c", direction = "d", clueRow = "cr", clueCol = "cc", arrowRaw = "k"
    }

    var isHorizontal: Bool { direction == 0 }
    var arrow: ArrowKind { ArrowKind(rawValue: arrowRaw) ?? .right }
    var letters: [Character] { Array(answer) }
    var length: Int { answer.count }
    var start: Pos { Pos(r: row, c: col) }
    var cluePos: Pos { Pos(r: clueRow, c: clueCol) }
    var isImage: Bool { emoji != nil }

    var cells: [Pos] {
        (0..<length).map { isHorizontal ? Pos(r: row, c: col + $0) : Pos(r: row + $0, c: col) }
    }
}

struct Level: Codable, Identifiable {
    let id: Int
    let w: Int
    let h: Int
    let words: [Word]
}

struct Tier: Codable {
    let from: Int
    let to: Int
    let name: String
}

struct LevelPack: Codable {
    let version: Int
    let tiers: [Tier]
    let levels: [Level]
    let daily: [Level]
}

/// Oynanabilir bir bulmacanın kimliği.
enum PuzzleRef: Hashable, Codable {
    case level(Int)
    case daily(String) // yyyy-MM-dd

    var key: String {
        switch self {
        case .level(let n): return "L\(n)"
        case .daily(let d): return "D\(d)"
        }
    }

    init?(key: String) {
        guard let first = key.first else { return nil }
        let rest = String(key.dropFirst())
        switch first {
        case "L":
            guard let n = Int(rest) else { return nil }
            self = .level(n)
        case "D":
            self = .daily(rest)
        default:
            return nil
        }
    }

    var levelNumber: Int? {
        if case .level(let n) = self { return n }
        return nil
    }

    var isDaily: Bool {
        if case .daily = self { return true }
        return false
    }
}

/// Izgaranın hücre yapısı (bölüm verisinden bir kez hesaplanır).
enum CellKind {
    case letter
    case clue([Int]) // bu hücredeki soruların kelime indeksleri (üstten alta)
    case block
}

struct PuzzleGrid {
    let width: Int
    let height: Int
    let kinds: [[CellKind]]
    let answerAt: [Pos: Character]
    let wordsAt: [Pos: [Int]]
    let wordCells: [[Pos]]

    init(level: Level) {
        width = level.w
        height = level.h
        var kinds = Array(repeating: Array(repeating: CellKind.block, count: level.w), count: level.h)
        var answerAt: [Pos: Character] = [:]
        var wordsAt: [Pos: [Int]] = [:]
        var clues: [Pos: [Int]] = [:]
        var wordCells: [[Pos]] = []
        for (i, word) in level.words.enumerated() {
            let cells = word.cells
            wordCells.append(cells)
            for (k, p) in cells.enumerated() where p.r < level.h && p.c < level.w {
                answerAt[p] = word.letters[k]
                wordsAt[p, default: []].append(i)
                kinds[p.r][p.c] = .letter
            }
            clues[word.cluePos, default: []].append(i)
        }
        for (p, list) in clues where p.r < level.h && p.c < level.w {
            let sorted = list.sorted { level.words[$0].arrow.stackOrder < level.words[$1].arrow.stackOrder }
            kinds[p.r][p.c] = .clue(sorted)
        }
        self.kinds = kinds
        self.answerAt = answerAt
        self.wordsAt = wordsAt
        self.wordCells = wordCells
    }
}

/// Bir bölümün kaydedilen anlık durumu.
struct PuzzleState: Codable {
    var letters: [String: String] = [:]
    var solved: [Int] = []
    var revealed: [String] = []
    var hinted: [Int] = []
    var hintsUsed: Int = 0
    var lettersUsed: Int = 0
    /// Rastgele harf ipucu kullanıldı mı (eski kayıtlarda yok → nil)
    var scatterUsed: Bool?
    var elapsed: Double = 0
    var selected: Int = 0
}

struct CompletionRecord: Codable {
    var time: Double
    var hints: Int
    var letters: Int
    var questions: Int
    var date: Date
}
