import SwiftUI

struct GameView: View {
    @StateObject private var vm: GameViewModel
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var levels: LevelStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss
    @State private var confirmRestart = false
    /// Soru paneli: "top" ekranın üstünde, "keyboard" klavyenin hemen üstünde
    @AppStorage("panelPosition") private var panelPosition = "top"

    init(ref: PuzzleRef, level: Level, store: ProgressStore, review: Bool) {
        _vm = StateObject(wrappedValue: GameViewModel(ref: ref, level: level, store: store, readOnly: review))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if vm.readOnly {
                SectionBand(title: "ÇÖZÜM", trailing: "\(vm.words.count) soru")
                    .padding(.horizontal, 10)
                    .padding(.top, 6)
            } else if panelPosition != "keyboard" {
                QuestionPanel(vm: vm)
                    .padding(.horizontal, 10)
                    .padding(.top, 6)
            }
            CrosswordGridView(vm: vm)
                .padding(.top, 6)
                .blur(radius: vm.isPaused ? 14 : 0)
            if !vm.readOnly {
                if panelPosition == "keyboard" {
                    QuestionPanel(vm: vm)
                        .padding(.horizontal, 10)
                        .padding(.bottom, 6)
                }
                TurkishKeyboard(vm: vm)
            }
        }
        .background(PaperBackground())
        .overlay {
            if vm.isPaused { pauseOverlay }
        }
        .overlay {
            if vm.isComplete {
                CompletionView(vm: vm, hasNext: hasNext, onNext: goNext, onMenu: { router.popToRoot() })
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: vm.isComplete)
        .animation(.easeInOut(duration: 0.2), value: vm.isPaused)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            vm.startTimer()
            #if DEBUG
            runDebugScenario()
            #endif
        }
        .onDisappear {
            vm.stopTimer()
            vm.flush()
        }
        .onChange(of: scenePhase) { _, phase in
            vm.sceneActive = phase == .active
            if phase != .active { vm.flush() }
        }
        .alert("Bölüm baştan başlasın mı?", isPresented: $confirmRestart) {
            Button("Vazgeç", role: .cancel) {}
            Button("Yeniden Başlat", role: .destructive) { vm.restart() }
        } message: {
            Text("Girdiğiniz tüm harfler silinir, ipucu ve harf hakları yenilenir.")
        }
    }

    // MARK: Başlık

    private var header: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Geri")

                VStack(alignment: .leading, spacing: 1) {
                    Text(levels.title(for: vm.ref).uppercased(with: Locale(identifier: "tr_TR")))
                        .font(Theme.headline(24))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if let n = vm.ref.levelNumber {
                        Text(levels.tierName(for: n))
                            .font(Theme.serifItalic(13))
                            .foregroundStyle(Theme.inkSoft)
                    } else {
                        Text("Günün bulmacası")
                            .font(Theme.serifItalic(13))
                            .foregroundStyle(Theme.inkSoft)
                    }
                }
                Spacer(minLength: 4)
                if !vm.readOnly {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(formatDuration(vm.elapsed))
                            .font(Theme.typewriter(18, bold: true))
                            .monospacedDigit()
                            .accessibilityLabel("Süre \(formatDuration(vm.elapsed))")
                        Text("\(vm.solvedCount)/\(vm.words.count) çözüldü")
                            .font(Theme.condensed(14))
                            .foregroundStyle(Theme.inkSoft)
                            .monospacedDigit()
                    }
                    Button { vm.isPaused = true } label: {
                        Image(systemName: "pause.fill").font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.paper)
                            .frame(width: 36, height: 36)
                            .background(Theme.ink)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Duraklat")
                }
            }
            .padding(.leading, 2)
            .padding(.trailing, 6)
            .padding(.bottom, 3)
            DoubleRule()
                .padding(.horizontal, 8)
        }
        .foregroundStyle(Theme.ink)
    }

    // MARK: Duraklatma

    private var pauseOverlay: some View {
        ZStack {
            Theme.ink.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("Bulmaca bekliyor")
                    .font(Theme.masthead(32))
                    .multilineTextAlignment(.center)
                DoubleRule()
                Text("Geçen süre: \(formatDuration(vm.elapsed))")
                    .font(Theme.typewriter(16))
                    .padding(.bottom, 4)
                Button("Devam Et") { vm.isPaused = false }
                    .buttonStyle(PaperButtonStyle(prominent: true))
                Button("Bölümü Yeniden Başlat") { confirmRestart = true }
                    .buttonStyle(PaperButtonStyle())
                Button("Ana Menü") {
                    vm.flush()
                    router.popToRoot()
                }
                .buttonStyle(PaperButtonStyle())
            }
            .padding(26)
            .frame(maxWidth: 340)
            .background(Theme.ivory)
            .clipShape(ClippingShape())
            .shadow(color: Theme.ink.opacity(0.3), radius: 6, x: 2, y: 4)
            .padding(24)
        }
        .foregroundStyle(Theme.ink)
    }

    #if DEBUG
    /// -senaryo dogru-birharf: ilk soruyu doğru, ikinciyi tek harf yanlış yazar (ekran testi için).
    private func runDebugScenario() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-senaryo"), i + 1 < args.count, !vm.readOnly else { return }
        vm.restart()
        if args[i + 1] == "rastgele" {
            vm.revealRandomLetters()
            return
        }
        if args[i + 1] == "bitir" {
            for index in vm.words.indices where !vm.solved.contains(index) {
                vm.tapClue(index)
                let letters = Array(vm.words[index].answer)
                for (p, ch) in zip(vm.grid.wordCells[index], letters) where !vm.isLocked(p) { vm.type(ch) }
            }
            return
        }
        for ch in vm.currentWord.answer { vm.type(ch) }
        if args[i + 1] == "dogru-birharf" {
            var letters = Array(vm.currentWord.answer)
            letters[letters.count - 1] = letters.last == "A" ? "E" : "A"
            for (p, ch) in zip(vm.grid.wordCells[vm.selected], letters) where !vm.isLocked(p) { vm.type(ch) }
        }
        vm.useHint()
    }
    #endif

    // MARK: Sonraki bölüm

    private var hasNext: Bool {
        guard let n = vm.ref.levelNumber else { return false }
        return n < levels.levelCount
    }

    private func goNext() {
        guard let n = vm.ref.levelNumber, n < levels.levelCount else {
            router.popToRoot()
            return
        }
        router.replaceTop(with: .game(.level(n + 1), review: false))
    }
}
