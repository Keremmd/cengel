import SwiftUI

struct LevelSelectView: View {
    @EnvironmentObject private var levels: LevelStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss
    @State private var completedChoice: Int?
    @State private var lockedNotice = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)

    var body: some View {
        let _ = progress.revision
        let current = progress.nextLevel(total: levels.levelCount)
        VStack(spacing: 0) {
            ScreenHeader(title: "BÖLÜM SEÇ", onBack: { dismiss() })
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14, pinnedViews: [.sectionHeaders]) {
                        ForEach(levels.pack.tiers, id: \.from) { tier in
                            Section {
                                LazyVGrid(columns: columns, spacing: 10) {
                                    ForEach(tier.from...min(tier.to, levels.levelCount), id: \.self) { n in
                                        levelTile(n, current: current).id(n)
                                    }
                                }
                                .padding(.horizontal, 14)
                            } header: {
                                SectionBand(title: "\(tier.name.uppercased())",
                                           trailing: "\(tier.from)–\(tier.to) · \(doneCount(tier))/\(tier.to - tier.from + 1)")
                                    .padding(.horizontal, 10)
                            }
                        }
                    }
                    .padding(.vertical, 12)
                }
                .onAppear { proxy.scrollTo(current, anchor: .center) }
            }
        }
        .background(PaperBackground())
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog("Bu bölümü çözdünüz", isPresented: Binding(
            get: { completedChoice != nil }, set: { if !$0 { completedChoice = nil } }
        ), titleVisibility: .visible) {
            if let n = completedChoice {
                Button("Çözümü Gör") { router.open(.game(.level(n), review: true)) }
                Button("Yeniden Oyna") {
                    progress.resetPuzzle(.level(n))
                    router.open(.game(.level(n), review: false))
                }
                Button("Vazgeç", role: .cancel) {}
            }
        }
        .alert("Bu bölüm henüz kilitli", isPresented: $lockedNotice) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Bölümler sırayla açılır. Önce sıradaki bölümü tamamlayın.")
        }
    }

    private func doneCount(_ tier: Tier) -> Int {
        (tier.from...tier.to).filter { progress.isCompleted($0) }.count
    }

    private func levelTile(_ n: Int, current: Int) -> some View {
        let done = progress.isCompleted(n)
        let unlocked = progress.isUnlocked(n)
        let inProgress = progress.state(for: .level(n)) != nil
        let isCurrent = n == current && !done
        return Button {
            if done {
                completedChoice = n
            } else if unlocked {
                router.open(.game(.level(n), review: false))
            } else {
                lockedNotice = true
            }
        } label: {
            ZStack {
                if isCurrent {
                    Theme.spot
                } else if unlocked {
                    Theme.ivory
                } else {
                    Theme.paperDeep
                }
                Text("\(n)")
                    .font(Theme.displayFixed(21))
                    .monospacedDigit()
                    .foregroundStyle(isCurrent ? Theme.onSpot : unlocked ? Theme.ink : Theme.inkSoft.opacity(0.5))
                if done {
                    // Kalemle atılmış onay işareti
                    Text("✓")
                        .font(Theme.penFixed(22))
                        .foregroundStyle(Theme.pen)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(.trailing, 4)
                        .offset(y: -3)
                        .accessibilityHidden(true)
                } else if !unlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Theme.inkSoft.opacity(0.55))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(5)
                } else if inProgress && !isCurrent {
                    Image(systemName: "pencil")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.pen)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(5)
                }
            }
            .frame(height: 52)
            .overlay(Rectangle().stroke(isCurrent ? Theme.onSpot : Theme.ink.opacity(unlocked ? 0.9 : 0.3),
                                        lineWidth: isCurrent ? 2.2 : 0.8))
        }
        .buttonStyle(PressDimStyle())
        .accessibilityLabel("Bölüm \(n)\(done ? ", çözüldü" : unlocked ? "" : ", kilitli")")
    }
}

/// Alt ekranlar için gazete başlığı: geri düğmesi, manşet harfli başlık ve çift çizgi.
struct ScreenHeader: View {
    let title: String
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Button(action: onBack) {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Geri")
                Text(title)
                    .font(Theme.headline(28))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("ÇENGEL")
                    .font(Theme.condensed(13, bold: true))
                    .tracking(2)
                    .foregroundStyle(Theme.inkSoft)
            }
            .padding(.leading, 2)
            .padding(.trailing, 10)
            DoubleRule().padding(.horizontal, 8)
        }
        .foregroundStyle(Theme.ink)
    }
}

extension String {
    /// "BÖLÜM SEÇ" → "Bölüm Seç" (Türkçe büyük/küçük harf kurallarıyla).
    var capitalizedTR: String {
        let tr = Locale(identifier: "tr_TR")
        return split(separator: " ").map { w -> String in
            let lower = w.lowercased(with: tr)
            return lower.prefix(1).uppercased(with: tr) + lower.dropFirst()
        }.joined(separator: " ")
    }
}
