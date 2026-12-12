import SwiftUI

@main
struct CengelApp: App {
    @StateObject private var levels = LevelStore()
    @StateObject private var progress = ProgressStore()
    @StateObject private var router = Router()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(levels)
                .environmentObject(progress)
                .environmentObject(router)
                .preferredColorScheme(.light)
                .tint(Theme.ink)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { progress.saveNow() }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var levels: LevelStore
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var router: Router
    @State private var showTutorial = false

    var body: some View {
        NavigationStack(path: $router.path) {
            MainMenuView(showTutorial: $showTutorial)
                .navigationDestination(for: Route.self) { route in
                    destination(route)
                }
        }
        .fullScreenCover(isPresented: $showTutorial) {
            TutorialView {
                progress.markTutorialSeen()
                showTutorial = false
            }
        }
        .onAppear {
            #if DEBUG
            // Ekran görüntüsü / test için: -onizleme <ekran> (oyun, bolumler, istatistik, menu)
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-onizleme"), i + 1 < args.count {
                switch args[i + 1] {
                case "oyun": router.open(.game(.level(1), review: false))
                case "cozum": router.open(.game(.level(1), review: true))
                case "bolumler": router.open(.levels)
                case "istatistik": router.open(.stats)
                case "rehber": showTutorial = true
                case "ayarlar": router.open(.settings)
                case "arsiv": router.open(.archive)
                default: break
                }
                return
            }
            #endif
            if !progress.tutorialSeen { showTutorial = true }
        }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .game(let ref, let review):
            if let level = levels.level(for: ref) {
                GameView(ref: ref, level: level, store: progress, review: review)
                    .id(ref.key + (review ? "-r" : ""))
            } else {
                Text("Bulmaca bulunamadı").font(Theme.serif(18))
            }
        case .levels:
            LevelSelectView()
        case .stats:
            StatsView()
        case .settings:
            SettingsView(showTutorial: $showTutorial)
        case .archive:
            ArchiveView()
        }
    }
}
