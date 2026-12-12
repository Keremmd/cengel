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
                                LazyVGrid(columns: columns, spacing: 8) {
                                    ForEach(tier.from...min(tier.to, levels.levelCount), id: \.self) { n in
                                        levelTile(n, current: current).id(n)
                                    }
                                }
                                .padding(.horizontal, 14)
                            } header: {
                                YellowBand(title: "\(tier.name.uppercased())",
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
        return Button {
            if done {
                completedChoice = n
            } else if unlocked {
                router.open(.game(.level(n), review: false))
            } else {
                lockedNotice = true
            }
        } label: {
            ZStack(alignment: .topTrailing) {
                Text("\(n)")
                    .font(Theme.serif(17, .bold))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(done ? Theme.solved : (n == current || inProgress) ? Theme.yellowSoft : unlocked ? Theme.ivory : Theme.block)
                    .foregroundStyle(unlocked ? Theme.ink : Theme.inkSoft.opacity(0.6))
                    .overlay(Rectangle().stroke(Theme.ink.opacity(unlocked ? 0.9 : 0.4), lineWidth: n == current ? 2 : 0.8))
                Group {
                    if done {
                        Image(systemName: "checkmark").foregroundStyle(Theme.solvedInk)
                    } else if !unlocked {
                        Image(systemName: "lock.fill").foregroundStyle(Theme.inkSoft.opacity(0.6))
                    } else if inProgress {
                        Image(systemName: "pencil").foregroundStyle(Theme.inkSoft)
                    }
                }
                .font(.system(size: 9, weight: .bold))
                .padding(4)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Bölüm \(n)\(done ? ", çözüldü" : unlocked ? "" : ", kilitli")")
    }
}

/// Alt ekranlar için sarı başlık şeridi.
struct ScreenHeader: View {
    let title: String
    let onBack: () -> Void

    var body: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold))
                    .frame(width: 34, height: 34)
            }
            .accessibilityLabel("Geri")
            Text(title).font(Theme.serif(18, .black)).tracking(0.8)
            Spacer()
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.yellow)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.ink).frame(height: 1.2) }
    }
}
