import SwiftUI

/// Eski bir bulmaca gazetesinin ilk sayfası gibi tasarlanmış ana menü.
struct MainMenuView: View {
    @EnvironmentObject private var levels: LevelStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var router: Router
    @Binding var showTutorial: Bool

    var body: some View {
        let _ = progress.revision
        ScrollView {
            VStack(spacing: 18) {
                masthead
                miniGrid
                menu
                footer
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
        }
        .background(PaperBackground())
        .toolbar(.hidden, for: .navigationBar)
    }

    private var masthead: some View {
        VStack(spacing: 6) {
            HStack {
                Text("SAYI \(progress.completedCount + 1)")
                Spacer()
                Text("FİYATI: ÜCRETSİZ")
            }
            .font(Theme.serif(10, .bold))
            .foregroundStyle(Theme.inkSoft)
            DoubleRule()
            Text("ÇENGEL")
                .font(Theme.masthead(64))
                .tracking(2)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text("BULMACA GAZETESİ")
                .font(Theme.serif(14, .black))
                .tracking(5)
            DoubleRule()
            HStack {
                Text(DailyCalendar.longFormatter.string(from: Date()))
                Spacer()
                Text("Reklamsız · İnternetsiz")
            }
            .font(Theme.serif(11).italic())
            .foregroundStyle(Theme.inkSoft)
        }
        .foregroundStyle(Theme.ink)
    }

    /// Süs amaçlı küçük çengel bulmaca kesiti.
    private var miniGrid: some View {
        let cells: [[String?]] = [
            ["→", "Ç", "E", "N", "G", "E", "L"],
            [nil, "A", "→", "E", "K", nil, nil],
            ["→", "Y", "A", "Z", "I", nil, nil],
        ]
        return VStack(spacing: 0) {
            ForEach(0..<cells.count, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<cells[r].count, id: \.self) { c in
                        let v = cells[r][c]
                        let isClue = v == "→" || v == "↓"
                        Text(v ?? "")
                            .font(isClue ? .system(size: 11, weight: .bold) : Theme.serif(17, .bold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                            .background(v == nil ? Theme.block : isClue ? Theme.clue : Theme.ivory)
                            .overlay(Rectangle().stroke(Theme.ink.opacity(0.8), lineWidth: 0.5))
                    }
                }
            }
        }
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1.4))
        .foregroundStyle(Theme.ink)
        .accessibilityHidden(true)
    }

    private var menu: some View {
        let next = progress.nextLevel(total: levels.levelCount)
        let todayKey = DailyCalendar.key()
        let dailyDone = progress.record(for: .daily(todayKey)) != nil
        return VStack(spacing: 13) {
            if let resume = progress.resumable {
                Button { router.open(.game(resume, review: false)) } label: {
                    menuLabel("Devam Et", detail: levels.title(for: resume), icon: "play.fill")
                }
                .buttonStyle(PaperButtonStyle(prominent: true))
            }
            Button { router.open(.game(.level(next), review: false)) } label: {
                menuLabel(progress.completedCount == 0 ? "Oyuna Başla" : "Sıradaki Bulmaca",
                          detail: "Bölüm \(next)", icon: "pencil")
            }
            .buttonStyle(PaperButtonStyle(prominent: progress.resumable == nil))
            Button { router.open(.levels) } label: {
                menuLabel("Bölüm Seç", detail: "\(progress.completedCount)/\(levels.levelCount)", icon: "square.grid.3x3")
            }
            .buttonStyle(PaperButtonStyle())
            Button { router.open(.game(.daily(todayKey), review: dailyDone)) } label: {
                menuLabel("Günün Bulmacası", detail: dailyDone ? "Çözüldü ✓" : DailyCalendar.shortTitle(todayKey),
                          icon: "calendar")
            }
            .buttonStyle(PaperButtonStyle())
            HStack(spacing: 13) {
                Button { router.open(.stats) } label: { smallLabel("İstatistik", icon: "chart.bar") }
                    .buttonStyle(PaperButtonStyle())
                Button { router.open(.archive) } label: { smallLabel("Arşiv", icon: "books.vertical") }
                    .buttonStyle(PaperButtonStyle())
            }
            HStack(spacing: 13) {
                Button { router.open(.settings) } label: { smallLabel("Ayarlar", icon: "gearshape") }
                    .buttonStyle(PaperButtonStyle())
                Button { showTutorial = true } label: { smallLabel("Nasıl Oynanır?", icon: "questionmark.circle") }
                    .buttonStyle(PaperButtonStyle())
            }
        }
    }

    private func menuLabel(_ title: String, detail: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).frame(width: 22)
            Text(title).lineLimit(1).minimumScaleFactor(0.75).layoutPriority(1)
            DottedLeader().padding(.horizontal, 2)
            Text(detail).font(Theme.serif(14).italic())
        }
        .padding(.horizontal, 14)
    }

    private func smallLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title).lineLimit(1).minimumScaleFactor(0.7)
        }
        .font(Theme.serif(15, .bold))
    }

    private var footer: some View {
        VStack(spacing: 4) {
            DoubleRule()
            Text("\(levels.levelCount) bölüm · Her bölümde 3 ipucu ve 3 harf hakkı")
            Text("Reklam yok, satın alma yok, internet gerekmez.")
        }
        .font(Theme.serif(11).italic())
        .foregroundStyle(Theme.inkSoft)
        .multilineTextAlignment(.center)
    }
}
