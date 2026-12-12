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
            Text(value).font(Theme.serif(16, .bold)).monospacedDigit()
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
    @State private var confirmReset = false

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "AYARLAR", onBack: { dismiss() })
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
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
                    Text("Soru kaynakları: elle yazılmış soru bankası; Türkçe Vikisözlük (tr.wiktionary.org, CC BY-SA 4.0) tanımlarından uyarlanan sözcük soruları; Wikidata (CC0) verilerinden üretilen coğrafya, ünlüler, eserler ve canlı türleri soruları.")
                        .font(Theme.serif(13).italic())
                        .foregroundStyle(Theme.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
            }
        }
        .tint(Theme.red)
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
         "Gazetelerden tanıdığınız klasik bulmaca. Sorular ızgaranın içindeki gri kutulardadır; cevaplar beyaz kutulara yazılır."),
        ("arrow.turn.down.right", "Oklara dikkat",
         "Her soru kutusundaki ok, cevabın nereden başlayıp hangi yöne gittiğini gösterir: → sağa, ↓ aşağı. Kıvrık oklar (↳ ↴) cevabın yan ya da alt kutudan başlayıp döndüğünü anlatır. Bir kutuda iki soru olabilir."),
        ("hand.tap", "Seç ve yaz",
         "Bir soruya ya da beyaz kutuya dokunun. Seçili soru üstteki panelde büyük harflerle görünür. Aynı kutuya tekrar dokunursanız yatay ile dikey arasında geçiş yaparsınız. Harfleri alttaki Türkçe klavyeyle yazın."),
        ("checkmark.seal", "Doğru mu, yanlış mı?",
         "Bir cevabı doldurduğunuzda kontrol edilir. Doğruysa kutular yeşile döner. Tek harf yanlışsa yalnızca o harf kırmızıyla işaretlenir. Daha fazla yanlış varsa cevabın tamamı işaretlenir."),
        ("lightbulb", "Yardım hakları",
         "Her bölümde 3 ipucu ve 3 harf hakkınız var. İpucu soruyla ilgili ek bir açıklama gösterir, Harf ise seçili cevaptan bir harfi açar. Haklar her yeni bölümde yenilenir. Satın alma yoktur."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Nasıl Oynanır?").font(Theme.headline(26))
                    Spacer()
                    Text("SAYFA \(page + 1)/\(pages.count)")
                        .font(Theme.condensed(12, bold: true)).tracking(1.2)
                        .foregroundStyle(Theme.red)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                DoubleRule().padding(.horizontal, 16)
            }
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { i in
                    VStack(spacing: 20) {
                        Spacer()
                        Image(systemName: pages[i].icon)
                            .font(.system(size: 54, weight: .light))
                            .frame(width: 120, height: 120)
                            .background(Theme.ivory)
                            .overlay(Rectangle().stroke(Theme.rule, lineWidth: 0.6).padding(4))
                            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1.4))
                        RedTag(text: "DERS \(i + 1)")
                        Text(pages[i].title)
                            .font(Theme.masthead(30))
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
                UIPageControl.appearance().currentPageIndicatorTintColor = UIColor(Theme.red)
                UIPageControl.appearance().pageIndicatorTintColor = UIColor(Theme.inkSoft.opacity(0.35))
            }
            HStack(spacing: 12) {
                Button("Geç") { onFinish() }
                    .buttonStyle(PaperButtonStyle())
                Button(page == pages.count - 1 ? "Başlayalım" : "İleri") {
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
