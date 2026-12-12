import SwiftUI

struct GameView: View {
    @StateObject private var vm: GameViewModel
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var levels: LevelStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss
    @State private var confirmRestart = false

    init(ref: PuzzleRef, level: Level, store: ProgressStore, review: Bool) {
        _vm = StateObject(wrappedValue: GameViewModel(ref: ref, level: level, store: store, readOnly: review))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if vm.readOnly {
                YellowBand(title: "ÇÖZÜM", trailing: "\(vm.words.count) soru")
                    .padding(.horizontal, 10)
                    .padding(.top, 6)
            } else {
                QuestionPanel(vm: vm)
                    .padding(.horizontal, 10)
                    .padding(.top, 6)
            }
            CrosswordGridView(vm: vm)
                .padding(.top, 6)
                .blur(radius: vm.isPaused ? 14 : 0)
            if !vm.readOnly {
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
        HStack(spacing: 10) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold))
                    .frame(width: 34, height: 34)
            }
            .accessibilityLabel("Geri")

            VStack(alignment: .leading, spacing: 0) {
                Text(levels.title(for: vm.ref).uppercased())
                    .font(Theme.serif(16, .black))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let n = vm.ref.levelNumber {
                    Text(levels.tierName(for: n))
                        .font(Theme.serif(12).italic())
                        .foregroundStyle(Theme.inkSoft)
                }
            }
            Spacer()
            if !vm.readOnly {
                Text("\(vm.solvedCount)/\(vm.words.count)")
                    .font(Theme.serif(14, .bold))
                    .monospacedDigit()
                Label(formatDuration(vm.elapsed), systemImage: "clock")
                    .font(Theme.typewriter(14))
                    .monospacedDigit()
                Button { vm.isPaused = true } label: {
                    Image(systemName: "pause.fill").font(.system(size: 15, weight: .bold))
                        .frame(width: 34, height: 34)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1))
                }
                .accessibilityLabel("Duraklat")
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.yellow)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.ink).frame(height: 1.2) }
    }

    // MARK: Duraklatma

    private var pauseOverlay: some View {
        ZStack {
            Theme.paper.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("DURAKLATILDI")
                    .font(Theme.masthead(30))
                DoubleRule().frame(width: 200)
                Text("Süre: \(formatDuration(vm.elapsed))")
                    .font(Theme.typewriter(16))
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
            .padding(28)
            .frame(maxWidth: 340)
            .background(Theme.ivory)
            .overlay(Rectangle().stroke(Theme.ink, lineWidth: 1.5))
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
