import SwiftUI

/// Ana menü: eski bir gazetenin birinci sayfası. Künye, manşet ve sütunlar.
struct MainMenuView: View {
    @EnvironmentObject private var levels: LevelStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var router: Router
    @Binding var showTutorial: Bool

    var body: some View {
        let _ = progress.revision
        ScrollView {
            VStack(spacing: 14) {
                masthead
                leadStory
                columns
                classifieds
                footer
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 24)
        }
        .background(PaperBackground())
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: Künye

    private var masthead: some View {
        VStack(spacing: 5) {
            HStack {
                Text("SAYI \(progress.completedCount + 1)")
                Spacer()
                Text(DailyCalendar.longFormatter.string(from: Date()).uppercased(with: Locale(identifier: "tr_TR")))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer()
                Text("FİYATI: 0 KR.")
            }
            .font(Theme.typewriter(10))
            .foregroundStyle(Theme.inkSoft)
            DoubleRule()
            Text("Çengel")
                .font(Theme.masthead(76))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.vertical, -6)
            HStack(spacing: 8) {
                Rectangle().fill(Theme.red).frame(height: 1.5)
                Text("BULMACA GAZETESİ")
                    .font(Theme.condensed(14, bold: true))
                    .tracking(4)
                    .foregroundStyle(Theme.red)
                    .fixedSize()
                Rectangle().fill(Theme.red).frame(height: 1.5)
            }
            HStack {
                Text("Reklamsız")
                Spacer()
                Text("·")
                Spacer()
                Text("İnternetsiz")
                Spacer()
                Text("·")
                Spacer()
                Text("Ücretsiz")
            }
            .font(Theme.serifItalic(12))
            .foregroundStyle(Theme.inkSoft)
            .padding(.horizontal, 20)
            DoubleRule()
        }
        .foregroundStyle(Theme.ink)
    }

    // MARK: Manşet

    private var leadStory: some View {
        let next = progress.nextLevel(total: levels.levelCount)
        let resume = progress.resumable
        let target: PuzzleRef = resume ?? .level(next)
        let title: String
        let detail: String
        if let resume {
            title = "\(levels.title(for: resume)) yarım kaldı"
            detail = "Kaldığınız yerden devam edin. Harfleriniz ve süreniz saklandı."
        } else if progress.completedCount == 0 {
            title = "Bulmacanın başına geçin"
            detail = "\(levels.levelCount) bölüm sizi bekliyor. İlk bulmaca \(levels.tierName(for: 1).lowercased(with: Locale(identifier: "tr_TR"))) kademesinden."
        } else {
            title = "Bölüm \(next) baskıda"
            detail = "\(levels.tierName(for: next)) kademesinde yeni bir çengel. Kalem elinizde mi?"
        }
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                RedTag(text: resume != nil ? "SON DAKİKA" : "MANŞET")
                Spacer()
                Text("\(progress.completedCount)/\(levels.levelCount) ÇÖZÜLDÜ")
                    .font(Theme.typewriter(11))
                    .foregroundStyle(Theme.inkSoft)
            }
            Text(title)
                .font(Theme.headline(32))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
            Text(detail)
                .font(Theme.serif(15))
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            Button { router.open(.game(target, review: false)) } label: {
                HStack(spacing: 8) {
                    Text(resume != nil ? "Devam Et" : progress.completedCount == 0 ? "Oyuna Başla" : "Sıradaki Bulmaca")
                    Image(systemName: "arrow.right").font(.system(size: 15, weight: .bold))
                }
            }
            .buttonStyle(PaperButtonStyle(prominent: true))
            .padding(.top, 4)
            if resume != nil, case .level(let n) = target, n != next {
                Button { router.open(.game(.level(next), review: false)) } label: {
                    Text("ya da Bölüm \(next)'e geç →").font(Theme.serifItalic(14)).underline()
                }
                .buttonStyle(.plain)
            }
        }
        .foregroundStyle(Theme.ink)
    }

    // MARK: Sütunlar

    private var columns: some View {
        let todayKey = DailyCalendar.key()
        let dailyDone = progress.record(for: .daily(todayKey)) != nil
        let day = Calendar.current.component(.day, from: Date())
        let month = DailyCalendar.monthName(Date())
        return VStack(spacing: 0) {
            ThinRule()
            HStack(alignment: .top, spacing: 0) {
                Button { router.open(.game(.daily(todayKey), review: dailyDone)) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("GÜNÜN BULMACASI")
                            .font(Theme.condensed(12, bold: true)).tracking(1.2)
                            .foregroundStyle(Theme.red)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(day)").font(Theme.masthead(46))
                            Text(month).font(Theme.headlineBook(18))
                        }
                        Text(dailyDone ? "Bugünkü çözüldü ✓" : "Her gün yeni bir bulmaca")
                            .font(Theme.serifItalic(13))
                            .foregroundStyle(Theme.inkSoft)
                        Text(dailyDone ? "Çözümü gör →" : "Çöz →")
                            .font(Theme.serif(14, .bold))
                            .padding(.top, 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                    .padding(.trailing, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Rectangle().fill(Theme.rule).frame(width: 0.8).padding(.vertical, 10)

                Button { router.open(.levels) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("BÖLÜMLER")
                            .font(Theme.condensed(12, bold: true)).tracking(1.2)
                            .foregroundStyle(Theme.red)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(progress.completedCount)").font(Theme.masthead(46))
                            Text("/ \(levels.levelCount)").font(Theme.headlineBook(18))
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Rectangle().fill(Theme.ivory)
                                Rectangle().fill(Theme.ink)
                                    .frame(width: geo.size.width * CGFloat(progress.completedCount) / CGFloat(max(levels.levelCount, 1)))
                            }
                            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 0.8))
                        }
                        .frame(height: 7)
                        .padding(.vertical, 3)
                        Text("Bölüm seç →")
                            .font(Theme.serif(14, .bold))
                            .padding(.top, 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                    .padding(.leading, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            ThinRule()
        }
        .foregroundStyle(Theme.ink)
    }

    // MARK: İlanlar

    private var classifieds: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionBand(title: "KÜÇÜK İLANLAR")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                adBox("İstatistik", "Süreleriniz, serileriniz", icon: "chart.bar") { router.open(.stats) }
                adBox("Arşiv", "Çözülen bulmacalar", icon: "books.vertical") { router.open(.archive) }
                adBox("Ayarlar", "Ses, titreşim, yazı", icon: "gearshape") { router.open(.settings) }
                adBox("Nasıl Oynanır?", "Kısa rehber", icon: "questionmark.circle") { showTutorial = true }
            }
        }
    }

    private func adBox(_ title: String, _ detail: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Image(systemName: icon).font(.system(size: 13, weight: .semibold))
                    Text(title).font(Theme.headline(18)).lineLimit(1).minimumScaleFactor(0.7)
                }
                Text(detail)
                    .font(Theme.serifItalic(12))
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .background(Theme.ivory.opacity(0.7))
            .overlay(Rectangle().stroke(Theme.rule, lineWidth: 0.6).padding(3))
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1.2))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
    }

    // MARK: Alt bilgi

    private var footer: some View {
        VStack(spacing: 8) {
            miniGrid.frame(width: 190)
            DoubleRule()
            Text("\(levels.levelCount) bölüm · Her bölümde 3 ipucu ve 3 harf hakkı")
            Text("Reklam yok, satın alma yok, internet gerekmez.")
        }
        .font(Theme.serifItalic(11))
        .foregroundStyle(Theme.inkSoft)
        .multilineTextAlignment(.center)
        .padding(.top, 6)
    }

    /// Süs amaçlı küçük çengel kesiti: siyah kareler ve tramlı soru kutuları.
    private var miniGrid: some View {
        let cells: [[String?]] = [
            ["→", "Ç", "E", "N", "G", "E", "L"],
            [nil, "A", "→", "E", "K", nil, "↓"],
            ["→", "Y", "A", "Z", "I", nil, "A"],
        ]
        return VStack(spacing: 0) {
            ForEach(0..<cells.count, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<cells[r].count, id: \.self) { c in
                        let v = cells[r][c]
                        let isClue = v == "→" || v == "↓"
                        ZStack {
                            if v == nil {
                                Theme.block
                            } else if isClue {
                                Theme.clue
                                Halftone(opacity: 0.14, spacing: 2.4, dot: 0.8)
                            } else {
                                Theme.ivory
                            }
                            Text(v ?? "")
                                .font(isClue ? .system(size: 9, weight: .bold) : Theme.pen(15))
                                .foregroundStyle(isClue ? Theme.ink : Theme.pen)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 26)
                        .overlay(Rectangle().stroke(Theme.rule, lineWidth: 0.5))
                    }
                }
            }
        }
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1.4))
        .accessibilityHidden(true)
    }
}

/// Basılınca hafifçe koyulaşan düz düğme.
struct PressDimStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.06 : 0)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}
