import SwiftUI

// MARK: - İstatistikler

struct StatsView: View {
    @EnvironmentObject private var levels: LevelStore
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let _ = progress.revision
        let records = Array(progress.data.completed.values)
        let daily = Array(progress.data.dailyCompleted.values)
        let all = records + daily
        let totalTime = all.reduce(0) { $0 + $1.time }
        let questions = all.reduce(0) { $0 + $1.questions }
        let hints = all.reduce(0) { $0 + $1.hints }
        let letters = all.reduce(0) { $0 + $1.letters }
        let clean = all.filter { $0.hints == 0 && $0.letters == 0 }.count
        let best = records.map(\.time).min()

        VStack(spacing: 0) {
            ScreenHeader(title: "İSTATİSTİKLER", onBack: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    YellowBand(title: "GENEL DURUM")
                    VStack(spacing: 9) {
                        statRow("Tamamlanan bölüm", "\(records.count)/\(levels.levelCount)")
                        statRow("Çözülen soru", "\(questions)")
                        statRow("Toplam süre", formatDuration(totalTime))
                        statRow("Bölüm başına ortalama", all.isEmpty ? "–" : formatDuration(totalTime / Double(all.count)))
                        statRow("En hızlı bölüm", best.map(formatDuration) ?? "–")
                        statRow("Yardımsız çözülen", "\(clean)")
                        statRow("Kullanılan ipucu", "\(hints)")
                        statRow("Açılan harf", "\(letters)")
                    }
                    YellowBand(title: "GÜNÜN BULMACASI")
                    VStack(spacing: 9) {
                        statRow("Çözülen günlük bulmaca", "\(daily.count)")
                        statRow("Seri (gün)", "\(progress.dailyStreak)")
                    }
                    YellowBand(title: "ZORLUK KADEMELERİ")
                    VStack(spacing: 12) {
                        ForEach(levels.pack.tiers, id: \.from) { tier in
                            let total = tier.to - tier.from + 1
                            let done = (tier.from...tier.to).filter { progress.isCompleted($0) }.count
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(tier.name).font(Theme.headline(17))
                                    Spacer()
                                    Text("\(done)/\(total)").font(Theme.serif(14)).monospacedDigit()
                                }
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Rectangle().fill(Theme.ivory)
                                        Rectangle().fill(Theme.ink)
                                            .frame(width: geo.size.width * CGFloat(done) / CGFloat(max(total, 1)))
                                    }
                                    .overlay(Rectangle().stroke(Theme.ink, lineWidth: 0.8))
                                }
                                .frame(height: 10)
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .foregroundStyle(Theme.ink)
        .background(PaperBackground())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .lastTextBaseline, spacing: 4) {
            Text(title).font(Theme.serif(16))
            DottedLeader()
            Text(value).font(Theme.typewriter(16, bold: true)).monospacedDigit()
        }
    }
}

// MARK: - Ayarlar

struct SettingsView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @Binding var showTutorial: Bool
    @AppStorage("soundOn") private var soundOn = true
    @AppStorage("hapticsOn") private var hapticsOn = true
    @AppStorage("textScale") private var textScale = 1.0
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("panelPosition") private var panelPosition = "top"
    @State private var confirmReset = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "AYARLAR", onBack: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    YellowBand(title: "GÖRÜNÜM")
                    Picker("Görünüm", selection: $appearance) {
                        Text("Sistem").tag("system")
                        Text("Gündüz baskısı").tag("light")
                        Text("Gece baskısı").tag("dark")
                    }
                    .pickerStyle(.segmented)
                    Text("Gece baskısında kâğıt koyulaşır, mürekkep açılır; karanlıkta göz yormaz.")
                        .font(Theme.serifItalic(13))
                        .foregroundStyle(Theme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)

                    YellowBand(title: "SORU PANELİ")
                    Picker("Soru paneli", selection: $panelPosition) {
                        Text("Ekranın üstünde").tag("top")
                        Text("Klavyenin üstünde").tag("keyboard")
                    }
                    .pickerStyle(.segmented)
                    Text("Seçili sorunun yazdığı panel. Klavyenin üstünde olursa soruyu okurken gözünüz yazdığınız yere yakın kalır.")
                        .font(Theme.serifItalic(13))
                        .foregroundStyle(Theme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)

                    YellowBand(title: "SES VE TİTREŞİM")
                    Toggle("Ses efektleri", isOn: $soundOn).font(Theme.serif(17))
                    Toggle("Titreşim", isOn: $hapticsOn).font(Theme.serif(17))

                    YellowBand(title: "YAZI BOYUTU")
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("A").font(Theme.serif(14))
                            Slider(value: $textScale, in: 0.85...1.4, step: 0.05)
                            Text("A").font(Theme.serif(24, .bold))
                        }
                        Text("Antalya ilçesi")
                            .font(Theme.serif(21 * textScale, .bold))
                        Text("Soru paneli ve ızgaradaki soru metinleri bu boyutta gösterilir.")
                            .font(Theme.serif(13).italic())
                            .foregroundStyle(Theme.inkSoft)
                    }

                    YellowBand(title: "OYUN")
                    Button { showTutorial = true } label: {
                        Label("Nasıl Oynanır?", systemImage: "questionmark.circle")
                    }
                    .buttonStyle(PaperButtonStyle())
                    Button { confirmReset = true } label: {
                        Label("Tüm İlerlemeyi Sıfırla", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(PaperButtonStyle())

                    YellowBand(title: "HAKKINDA")
                    Text("Çengel; tamamen ücretsiz, reklamsız ve internetsiz çalışan bir bulmaca oyunudur. Hesap, abonelik ya da satın alma yoktur. İlerlemeniz yalnızca bu cihazda saklanır.")
                        .font(Theme.serif(15))
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Soru kaynakları: elle yazılmış soru bankası; Türkçe Vikisözlük (tr.wiktionary.org, CC BY-SA 4.0) tanımlarından uyarlanan sözcük soruları; Wikidata (CC0) verilerinden üretilen coğrafya, ünlüler, eserler ve canlı türleri soruları. Yazı tipleri: Anton, Noticia Text, Barlow Condensed, Courier Prime ve Patrick Hand (SIL Open Font License).")
                        .font(Theme.serif(13).italic())
                        .foregroundStyle(Theme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
            }
        }
        .tint(Theme.pen)
        .foregroundStyle(Theme.ink)
        .background(PaperBackground())
        .toolbar(.hidden, for: .navigationBar)
        .alert("Tüm ilerleme silinsin mi?", isPresented: $confirmReset) {
            Button("Vazgeç", role: .cancel) {}
            Button("Sıfırla", role: .destructive) { progress.resetAll() }
        } message: {
            Text("Çözdüğünüz bölümler, istatistikler ve yarım kalan bulmacalar silinir. Bu işlem geri alınamaz.")
        }
    }
}

// MARK: - Arşiv

struct ArchiveView: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let _ = progress.revision
        let levelItems = progress.data.completed.sorted { $0.key > $1.key }
        let dailyItems = progress.data.dailyCompleted.sorted { $0.key > $1.key }
        VStack(spacing: 0) {
            ScreenHeader(title: "ÇÖZÜLEN BULMACALAR", onBack: { dismiss() })
            if levelItems.isEmpty && dailyItems.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "books.vertical").font(.system(size: 40))
                    Text("Arşiv henüz boş").font(Theme.serif(20, .bold))
                    Text("Çözdüğünüz bulmacalar burada saklanır.")
                        .font(Theme.serif(15).italic())
                        .foregroundStyle(Theme.inkSoft)
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        if !dailyItems.isEmpty {
                            YellowBand(title: "GÜNÜN BULMACALARI", trailing: "\(dailyItems.count)")
                            ForEach(dailyItems, id: \.key) { key, record in
                                row(title: "Günün Bulmacası · \(DailyCalendar.shortTitle(key))", record: record) {
                                    router.open(.game(.daily(key), review: true))
                                }
                            }
                        }
                        if !levelItems.isEmpty {
                            YellowBand(title: "BÖLÜMLER", trailing: "\(levelItems.count)")
                            ForEach(levelItems, id: \.key) { n, record in
                                row(title: "Bölüm \(n)", record: record) {
                                    router.open(.game(.level(n), review: true))
                                }
                            }
                        }
                    }
                    .padding(14)
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .background(PaperBackground())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func row(title: String, record: CompletionRecord, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(Theme.serif(17, .bold))
                    Text("\(formatDuration(record.time)) · \(record.hints) ipucu · \(record.letters) harf")
                        .font(Theme.serif(13).italic())
                        .foregroundStyle(Theme.inkSoft)
                }
                Spacer()
                Image(systemName: "chevron.right")
            }
            .padding(12)
            .background(Theme.ivory)
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Nasıl Oynanır

struct TutorialView: View {
    let onFinish: () -> Void
    @State private var page = 0

    private let pages: [(icon: String, title: String, text: String)] = [
        ("newspaper", "Çengel Bulmaca nedir?",
         "Gazetelerden tanıdığınız klasik bulmaca. Sorular ızgaranın içindeki sarı tramlı kutulardadır; cevaplar açık renkli kutulara yazılır."),
        ("arrow.turn.down.right", "Oklara dikkat",
         "Her soru kutusundaki ok, cevabın nereden başlayıp hangi yöne gittiğini gösterir: → sağa, ↓ aşağı. Kıvrık oklar (↳ ↴) cevabın yan ya da alt kutudan başlayıp döndüğünü anlatır. Bir kutuda iki soru olabilir."),
        ("hand.tap", "Seç ve yaz",
         "Bir soruya ya da beyaz kutuya dokunun. Seçili soru üstteki panelde büyük harflerle görünür. Aynı kutuya tekrar dokunursanız yatay ile dikey arasında geçiş yaparsınız. Harfleri alttaki Türkçe klavyeyle yazın."),
        ("checkmark.seal", "Doğru mu, yanlış mı?",
         "Bir cevabı doldurduğunuzda kontrol edilir. Doğruysa kutular yeşile döner. Tek harf yanlışsa yalnızca o harf kırmızıyla işaretlenir. Daha fazla yanlış varsa cevabın tamamı işaretlenir."),
        ("lightbulb", "Yardım hakları",
         "Her bölümde 3 ipucu, 3 harf ve 1 rastgele hakkınız var. İpucu soruyla ilgili ek bir açıklama gösterir, Harf Aç seçili cevaptan bir harfi açar, Rastgele ise ızgaranın farklı yerlerinde 4 harf birden açar. Haklar her yeni bölümde yenilenir. Satın alma yoktur."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("NASIL OYNANIR?").font(Theme.headline(28)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text("\(page + 1)/\(pages.count)")
                        .font(Theme.typewriter(14, bold: true))
                        .foregroundStyle(Theme.inkSoft)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                DoubleRule().padding(.horizontal, 16)
            }
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { i in
                    VStack(spacing: 20) {
                        Spacer()
                        TutorialDemo(page: i)
                            .padding(.bottom, 6)
                        Text(pages[i].title.uppercased(with: Locale(identifier: "tr_TR")))
                            .font(Theme.masthead(32))
                            .multilineTextAlignment(.center)
                        DoubleRule().frame(width: 160)
                        Text(pages[i].text)
                            .font(Theme.serif(18))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                    }
                    .padding(.horizontal, 28)
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .never))
            .onAppear {
                UIPageControl.appearance().currentPageIndicatorTintColor = UIColor(Theme.ink)
                UIPageControl.appearance().pageIndicatorTintColor = UIColor(Theme.inkSoft.opacity(0.35))
            }
            HStack(spacing: 12) {
                Button("GEÇ") { onFinish() }
                    .buttonStyle(PaperButtonStyle())
                Button(page == pages.count - 1 ? "BAŞLAYALIM" : "İLERİ") {
                    if page == pages.count - 1 { onFinish() } else { withAnimation { page += 1 } }
                }
                .buttonStyle(PaperButtonStyle(prominent: true))
            }
            .padding(20)
        }
        .foregroundStyle(Theme.ink)
        .background(PaperBackground())
    }
}

/// Rehber sayfalarındaki küçük, gerçek bulmaca kutularıyla çizilmiş örnekler.
private struct TutorialDemo: View {
    let page: Int
    private let s: CGFloat = 60

    var body: some View {
        Group {
            switch page {
            case 0:
                row([.clue("Yuva, konut"), .letter("E", .normal), .letter("V", .normal), .block])
            case 1:
                VStack(spacing: 0) {
                    row([.clue("Sağa →"), .letter("", .normal), .letter("", .normal)])
                    row([.block, .clue("Aşağı ↓"), .block])
                }
            case 2:
                row([.clue("Başkent"), .letter("A", .highlighted), .letter("N", .highlighted), .letter("", .cursor), .letter("", .highlighted)])
            case 3:
                VStack(spacing: 8) {
                    row([.letter("E", .solved), .letter("K", .solved), .letter("Ş", .solved), .letter("İ", .solved)])
                    row([.letter("E", .normal), .letter("K", .normal), .letter("Ş", .normal), .letter("A", .wrong)])
                }
            default:
                HStack(spacing: 8) {
                    Label("İpucu 3", systemImage: "lightbulb")
                        .padding(.horizontal, 10).frame(height: 44)
                        .background(Theme.spot).foregroundStyle(Theme.onSpot)
                        .overlay(Rectangle().stroke(Theme.onSpot, lineWidth: 1))
                    Label("Harf Aç 3", systemImage: "character.cursor.ibeam")
                        .padding(.horizontal, 10).frame(height: 44)
                        .background(Theme.ivory)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1))
                    Label("Rastgele 1", systemImage: "die.face.5")
                        .padding(.horizontal, 10).frame(height: 44)
                        .background(Theme.ivory)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1))
                }
                .font(Theme.labelFixed(16, bold: true))
            }
        }
        .accessibilityHidden(true)
    }

    enum Demo { case clue(String), letter(String, LetterStyle), block }

    private func row(_ cells: [Demo]) -> some View {
        HStack(spacing: 0) {
            ForEach(cells.indices, id: \.self) { i in
                cell(cells[i]).frame(width: s, height: s)
                    .overlay(Rectangle().stroke(Theme.rule.opacity(0.85), lineWidth: 0.6))
            }
        }
        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 2))
    }

    @ViewBuilder
    private func cell(_ d: Demo) -> some View {
        switch d {
        case .clue(let text):
            ZStack {
                SpotScreen(coverage: 0.3, spacing: 3.4)
                Text(text).font(Theme.labelFixed(10)).multilineTextAlignment(.center).padding(2)
            }
        case .letter(let ch, let style):
            ZStack {
                switch style {
                case .highlighted: Theme.select
                case .cursor: Theme.cursor
                case .solved: Theme.solved
                case .wrong, .wrongWord: Theme.wrong
                case .normal: Theme.ivory
                }
                Text(ch)
                    .font(Theme.penFixed(28))
                    .foregroundStyle(style == .solved ? Theme.solvedInk : style == .wrong ? Theme.wrongInk : Theme.pen)
            }
        case .block:
            Theme.block
        }
    }
}
