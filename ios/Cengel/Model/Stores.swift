import Foundation
import SwiftUI

/// Uygulamaya gömülü bölümleri yükler. İnternet bağlantısı gerekmez.
final class LevelStore: ObservableObject {
    let pack: LevelPack

    init() {
        guard
            let url = Bundle.main.url(forResource: "levels", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let pack = try? JSONDecoder().decode(LevelPack.self, from: data)
        else {
            fatalError("levels.json yüklenemedi")
        }
        self.pack = pack
    }

    var levelCount: Int { pack.levels.count }

    func level(_ n: Int) -> Level? {
        guard n >= 1, n <= pack.levels.count else { return nil }
        return pack.levels[n - 1]
    }

    func level(for ref: PuzzleRef) -> Level? {
        switch ref {
        case .level(let n):
            return level(n)
        case .daily(let key):
            guard !pack.daily.isEmpty, let date = DailyCalendar.date(from: key) else { return nil }
            let day = Calendar(identifier: .gregorian).ordinality(of: .day, in: .year, for: date) ?? 1
            return pack.daily[(day - 1) % pack.daily.count]
        }
    }

    func tierName(for n: Int) -> String {
        pack.tiers.first { $0.from <= n && n <= $0.to }?.name ?? ""
    }

    func title(for ref: PuzzleRef) -> String {
        switch ref {
        case .level(let n): return "Bölüm \(n)"
        case .daily(let key): return "Günün Bulmacası · \(DailyCalendar.shortTitle(key))"
        }
    }
}

enum DailyCalendar {
    private static let keyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let titleFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "d MMMM"
        return f
    }()

    static let longFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "d MMMM yyyy, EEEE"
        return f
    }()

    static func key(for date: Date = Date()) -> String { keyFormatter.string(from: date) }
    static func date(from key: String) -> Date? { keyFormatter.date(from: key) }

    private static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "MMMM"
        return f
    }()

    static func monthName(_ date: Date) -> String { monthFormatter.string(from: date) }

    static func shortTitle(_ key: String) -> String {
        guard let d = date(from: key) else { return key }
        return titleFormatter.string(from: d)
    }
}

struct SaveData: Codable {
    var completed: [Int: CompletionRecord] = [:]
    var dailyCompleted: [String: CompletionRecord] = [:]
    var inProgress: [String: PuzzleState] = [:]
    var lastPlayed: String?
    var tutorialSeen = false
}

/// Oyuncu ilerlemesini cihazda saklar (Application Support/ilerleme.json).
@MainActor
final class ProgressStore: ObservableObject {
    private(set) var data = SaveData()
    /// Menüler gibi özet ekranları yenilemek için artırılır.
    @Published private(set) var revision = 0

    private let url: URL
    private var pendingSave: Task<Void, Never>?

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent("ilerleme.json")
        if let raw = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(SaveData.self, from: raw) {
            data = decoded
        }
    }

    // MARK: Okuma

    var maxCompletedLevel: Int { data.completed.keys.max() ?? 0 }
    var completedCount: Int { data.completed.count }

    func isCompleted(_ n: Int) -> Bool { data.completed[n] != nil }
    func isUnlocked(_ n: Int) -> Bool { n <= maxCompletedLevel + 1 }
    func record(for ref: PuzzleRef) -> CompletionRecord? {
        switch ref {
        case .level(let n): return data.completed[n]
        case .daily(let d): return data.dailyCompleted[d]
        }
    }
    func state(for ref: PuzzleRef) -> PuzzleState? { data.inProgress[ref.key] }

    /// "Devam Et" için yarım kalan son bulmaca.
    var resumable: PuzzleRef? {
        guard let key = data.lastPlayed, data.inProgress[key] != nil, let ref = PuzzleRef(key: key) else { return nil }
        return ref
    }

    /// Henüz çözülmemiş ilk bölüm.
    func nextLevel(total: Int) -> Int {
        var n = 1
        while n <= total, data.completed[n] != nil { n += 1 }
        return min(n, total)
    }

    var dailyStreak: Int {
        var streak = 0
        var day = Date()
        let cal = Calendar(identifier: .gregorian)
        if data.dailyCompleted[DailyCalendar.key(for: day)] == nil {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        while data.dailyCompleted[DailyCalendar.key(for: day)] != nil {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return streak
    }

    var tutorialSeen: Bool { data.tutorialSeen }

    // MARK: Yazma

    func saveState(_ state: PuzzleState, for ref: PuzzleRef) {
        data.inProgress[ref.key] = state
        if data.lastPlayed != ref.key {
            data.lastPlayed = ref.key
            revision += 1
        }
        scheduleSave()
    }

    func complete(_ ref: PuzzleRef, record: CompletionRecord) {
        data.inProgress[ref.key] = nil
        if data.lastPlayed == ref.key { data.lastPlayed = nil }
        switch ref {
        case .level(let n): data.completed[n] = record
        case .daily(let d): data.dailyCompleted[d] = record
        }
        revision += 1
        saveNow()
    }

    func resetPuzzle(_ ref: PuzzleRef) {
        data.inProgress[ref.key] = nil
        revision += 1
        saveNow()
    }

    func markTutorialSeen() {
        data.tutorialSeen = true
        revision += 1
        saveNow()
    }

    func resetAll() {
        let seen = data.tutorialSeen
        data = SaveData()
        data.tutorialSeen = seen
        revision += 1
        saveNow()
    }

    func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        guard let raw = try? JSONEncoder().encode(data) else { return }
        try? raw.write(to: url, options: .atomic)
    }
}

/// Gezinme yolu.
enum Route: Hashable {
    case game(PuzzleRef, review: Bool)
    case levels
    case stats
    case settings
    case archive
}

@MainActor
final class Router: ObservableObject {
    @Published var path: [Route] = []

    func open(_ route: Route) { path.append(route) }

    func replaceTop(with route: Route) {
        if !path.isEmpty { path.removeLast() }
        path.append(route)
    }

    func popToRoot() { path.removeAll() }
}
