import SwiftUI

/// Ana menü: Cumartesi bulmaca ekinin kapağı. Gazetenin adı da bir bulmaca satırı.
struct MainMenuView: View {
    @EnvironmentObject private var levels: LevelStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var router: Router
    @Binding var showTutorial: Bool
    @AppStorage("appearance") private var appearance = "system"

    var body: some View {
        let _ = progress.revision
        ScrollView {
            VStack(spacing: 18) {
                masthead
                leadStory
                columns
                contents
                footer
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .background(PaperBackground())
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: Künye: ad bir bulmaca satırı

    private var masthead: some View {
        VStack(spacing: 8) {
            HStack {
                Text("CUMARTESİ EKİ")
                Spacer()
                Text(DailyCalendar.longFormatter.string(from: Date()))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer()
                Text("SAYI \(progress.completedCount + 1)")
            }
            .font(Theme.typewriter(11))
            .foregroundStyle(Theme.inkSoft)
            DoubleRule()
            MastheadRow()
                .padding(.vertical, 4)
            HStack(alignment: .firstTextBaseline) {
                Text("BULMACA EKİ")
                    .font(Theme.condensed(15, bold: true))
                    .tracking(3)
                Spacer()
                Text("Reklamsız · İnternetsiz · Ücretsiz")
                    .font(Theme.serifItalic(13))
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            DoubleRule()
        }
        .foregroundStyle(Theme.ink)
    }

    // MARK: Manşet

    private var leadStory: some View {
        let next = progress.nextLevel(total: levels.levelCount)
        let resume = progress.resumable
        let target: PuzzleRef = resume ?? .level(next)
        let tr = Locale(identifier: "tr_TR")
        let title: String
        let detail: String
        if let resume {
            title = "\(levels.title(for: resume)) yarım kaldı"
            detail = "Harfleriniz ve süreniz saklandı. Kaldığınız kutudan devam edin."
        } else if progress.completedCount == 0 {
            title = "İlk bulmaca baskıda"
            detail = "\(levels.levelCount.formatted()) bölüm, her birinde 15–18 soru. \(levels.tierName(for: 1)) kademesinden başlıyoruz."
        } else {
            title = "Bölüm \(next) baskıda"
            detail = "\(levels.tierName(for: next)) kademesinde yeni bir çengel sizi bekliyor."
        }
        return VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased(with: tr))
                .font(Theme.masthead(38))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .font(Theme.serif(16))
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            Button { router.open(.game(target, review: false)) } label: {
                HStack(spacing: 10) {
                    Text(resume != nil ? "DEVAM ET" : progress.completedCount == 0 ? "OYUNA BAŞLA" : "SIRADAKİ BULMACA")
                    Image(systemName: "arrow.right").font(.system(size: 16, weight: .bold))
                }
            }
            .buttonStyle(PaperButtonStyle(prominent: true))
            .padding(.top, 2)
            if resume != nil, case .level(let n) = target, n != next {
                Button { router.open(.game(.level(next), review: false)) } label: {
                    Text("Ya da Bölüm \(next) ile başlayın").font(Theme.serifItalic(15)).underline()
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
        }
        .foregroundStyle(Theme.ink)
    }

    // MARK: İki sütun

    private var columns: some View {
        let todayKey = DailyCalendar.key()
        let dailyDone = progress.record(for: .daily(todayKey)) != nil
        let day = Calendar.current.component(.day, from: Date())
        let month = DailyCalendar.monthName(Date())
        return VStack(spacing: 0) {
            ThinRule()
            HStack(alignment: .top, spacing: 0) {
                Button { router.open(.game(.daily(todayKey), review: dailyDone)) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Günün Bulmacası").font(Theme.serif(15, .bold))
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(day)").font(Theme.masthead(52))
                            Text(month.uppercased(with: Locale(identifier: "tr_TR")))
                                .font(Theme.condensed(17, bold: true))
                        }
                        Text(dailyDone ? "Bugünkü çözüldü" : "Her gün yeni bir bulmaca")
                            .font(Theme.serifItalic(14))
                            .foregroundStyle(Theme.inkSoft)
                        HStack(spacing: 4) {
                            Text(dailyDone ? "Çözümü gör" : "Çöz")
                            Image(systemName: "arrow.right").font(.system(size: 12, weight: .bold))
                        }
                        .font(Theme.condensed(17, bold: true))
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                    .padding(.trailing, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressDimStyle())

                Rectangle().fill(Theme.rule).frame(width: 0.8).padding(.vertical, 10)

                Button { router.open(.levels) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Bölümler").font(Theme.serif(15, .bold))
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(progress.completedCount)").font(Theme.masthead(52))
                            Text("/ \(levels.levelCount.formatted())").font(Theme.condensed(17, bold: true))
                        }
                        ProgressStrip(value: Double(progress.completedCount) / Double(max(levels.levelCount, 1)))
                            .frame(height: 8)
                            .padding(.vertical, 5)
                        HStack(spacing: 4) {
                            Text("Bölüm seç")
                            Image(systemName: "arrow.right").font(.system(size: 12, weight: .bold))
                        }
                        .font(Theme.condensed(17, bold: true))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                    .padding(.leading, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressDimStyle())
            }
            ThinRule()
        }
        .foregroundStyle(Theme.ink)
    }

    // MARK: İçindekiler

    private var contents: some View {
        let archived = progress.data.completed.count + progress.data.dailyCompleted.count
        let appearanceName = appearance == "dark" ? "Gece baskısı" : appearance == "light" ? "Gündüz baskısı" : "Sistem"
        return VStack(spacing: 0) {
            SectionBand(title: "İÇİNDEKİLER")
            contentsRow("İstatistikler", detail: "\(progress.completedCount) bölüm", icon: "chart.bar") { router.open(.stats) }
            contentsRow("Çözülen Bulmacalar", detail: "\(archived) bulmaca", icon: "books.vertical") { router.open(.archive) }
            contentsRow("Ayarlar", detail: appearanceName, icon: "gearshape") { router.open(.settings) }
            contentsRow("Nasıl Oynanır?", detail: "Kısa rehber", icon: "questionmark.circle", last: true) { showTutorial = true }
        }
    }

    private func contentsRow(_ title: String, detail: String, icon: String, last: Bool = false,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 20)
                    Text(title).font(Theme.serif(18, .bold)).lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .layoutPriority(2)
                    DottedLeader()
                    Text(detail)
                        .font(Theme.typewriter(13))
                        .foregroundStyle(Theme.inkSoft)
                        .lineLimit(1)
                        .layoutPriority(1)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.inkSoft)
                }
                .padding(.vertical, 13)
                .padding(.horizontal, 2)
                if !last { ThinRule(color: Theme.rule.opacity(0.4)) }
            }
            .foregroundStyle(Theme.ink)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
    }

    // MARK: Alt bilgi

    private var footer: some View {
        VStack(spacing: 6) {
            DoubleRule()
            Text("\(levels.levelCount.formatted()) bölüm · Her bölümde 3 ipucu ve 3 harf açma hakkı")
            Text("Reklam yok, satın alma yok, internet gerekmez.")
        }
        .font(Theme.serifItalic(12))
        .foregroundStyle(Theme.inkSoft)
        .multilineTextAlignment(.center)
    }
}

/// Gazetenin adı, bir çengel satırı olarak: soru kutusu, ok ve basılı harfler.
private struct MastheadRow: View {
    private let letters = Array("ÇENGEL")

    var body: some View {
        GeometryReader { geo in
            let cell = floor(geo.size.width / CGFloat(letters.count + 1))
            HStack(spacing: 0) {
                ZStack {
                    SpotScreen(coverage: 0.32, spacing: 3.4)
                    Text("Bulmacanın en sevilen türü")
                        .font(Theme.labelFixed(cell * 0.21))
                        .multilineTextAlignment(.center)
                        .lineSpacing(-1.5)
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 3)
                }
                .frame(width: cell, height: cell)
                .overlay(alignment: .trailing) {
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: cell * 0.16))
                        .offset(x: cell * 0.09)
                }
                .zIndex(1)
                ForEach(letters.indices, id: \.self) { i in
                    Text(String(letters[i]))
                        .font(Theme.displayFixed(cell * 0.66))
                        .frame(width: cell, height: cell)
                        .background(Theme.ivory)
                        .overlay(Rectangle().stroke(Theme.rule, lineWidth: 0.6))
                }
            }
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 2.4))
            .frame(width: geo.size.width, alignment: .center)
        }
        .aspectRatio(CGFloat(letters.count + 1), contentMode: .fit)
        .foregroundStyle(Theme.ink)
        .accessibilityElement()
        .accessibilityLabel("Çengel")
        .accessibilityAddTraits(.isHeader)
    }
}

/// İnce ilerleme şeridi: boş kısım kâğıt, dolu kısım mürekkep.
struct ProgressStrip: View {
    let value: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Theme.ivory
                Theme.ink.frame(width: geo.size.width * min(max(value, 0), 1))
            }
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 0.8))
        }
        .accessibilityElement()
        .accessibilityValue("%\(Int(value * 100))")
    }
}
