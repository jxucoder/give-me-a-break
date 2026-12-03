import SwiftUI
#if !APP_STORE
import Sparkle
#endif

struct GeneralSettingsView: View {
    @ObservedObject var settingsVM = SettingsViewModel.shared
    @AppStorage(AppLanguage.preferenceKey) private var language = AppLanguage.automatic
    #if !APP_STORE
    let updater: SPUUpdater
    @State private var canCheckForUpdates = false
    #endif

    var body: some View {
        Form {
            Section {
                Picker("Language", selection: $language) {
                    Text("Automatic (System)").tag(AppLanguage.automatic)
                    ForEach(AppLanguage.allCases.filter { $0 != .automatic }, id: \.self) { option in
                        Text(verbatim: option.nativeName).tag(option)
                    }
                }
                .pickerStyle(.menu)

                Toggle("Launch at Login", isOn: Binding(
                    get: { settingsVM.settings.launchAtLogin },
                    set: { settingsVM.toggleLaunchAtLogin($0) }
                ))
                .tint(.blue)

                Toggle("Show in Dock", isOn: $settingsVM.settings.showInDock)
                    .tint(.blue)

                Toggle("Play Notification Sounds", isOn: $settingsVM.settings.playSounds)
                    .tint(.blue)

                Toggle("Skip reminders while idle", isOn: $settingsVM.settings.skipWhenIdle)
                    .tint(.blue)

                if settingsVM.settings.skipWhenIdle {
                    Stepper(
                        "Idle after \(settingsVM.settings.idleThresholdMinutes) min",
                        value: $settingsVM.settings.idleThresholdMinutes,
                        in: 1...30
                    )
                }
            }

            Section("Overlay Reminders") {
                HStack {
                    Text("Auto-dismiss after")
                    Spacer()
                    Text("\(settingsVM.settings.overlayDismissSeconds)s")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                Slider(
                    value: Binding(
                        get: { Double(settingsVM.settings.overlayDismissSeconds) },
                        set: { settingsVM.settings.overlayDismissSeconds = Int($0) }
                    ),
                    in: 10...60,
                    step: 5
                )

                Text("Applies to Banner and Fullscreen overlay modes. Set display mode per reminder from the menu bar.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            #if !APP_STORE
            Section("Updates") {
                Toggle("Automatically check for updates", isOn: Binding(
                    get: { updater.automaticallyChecksForUpdates },
                    set: { updater.automaticallyChecksForUpdates = $0 }
                ))
                .tint(.blue)

                Button("Check for Updates...") {
                    updater.checkForUpdates()
                }
                .disabled(!canCheckForUpdates)
            }
            #endif

            Section("Notification Permission") {
                HStack {
                    Text("Status:")
                    Text(settingsVM.notificationStatusLabel)
                        .foregroundStyle(.secondary)
                }

                if settingsVM.notificationStatus == .denied {
                    Text("Notification mode will fall back to a banner. You can also enable notifications in System Settings > Notifications > Give Me A Break.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: language) {
            Task {
                await NotificationService.shared.refreshActionTranslations()
            }
        }
        .task {
            await settingsVM.refreshNotificationStatus()
        }
        #if !APP_STORE
        .onReceive(updater.publisher(for: \.canCheckForUpdates)) { value in
            canCheckForUpdates = value
        }
        #endif
    }
}
