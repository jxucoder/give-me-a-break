import SwiftUI
#if !APP_STORE
import Sparkle
#endif

@main
struct GiveMeABreakApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @ObservedObject private var menuBar = MenuBarViewModel.shared
    #if !APP_STORE
    private let updaterController = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    #endif

    var body: some Scene {
        MenuBarExtra {
            MenuBarView()
                .appLanguage()
        } label: {
            Label("Give Me A Break", systemImage: menuBar.isPaused ? "cup.and.saucer" : "cup.and.saucer.fill")
        }
        .menuBarExtraStyle(.window)

        Settings {
            #if !APP_STORE
            SettingsView(updater: updaterController.updater)
                .appLanguage()
            #else
            SettingsView()
                .appLanguage()
            #endif
        }
    }
}

private struct AppLanguageModifier: ViewModifier {
    @AppStorage(AppLanguage.preferenceKey) private var language = AppLanguage.automatic
    @Environment(\.locale) private var systemLocale

    func body(content: Content) -> some View {
        content.environment(\.locale, language.localeOverride ?? systemLocale)
    }
}

extension View {
    func appLanguage() -> some View {
        modifier(AppLanguageModifier())
    }
}
