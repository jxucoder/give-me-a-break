import SwiftUI

struct LLMSettingsView: View {
    @ObservedObject var settingsVM = SettingsViewModel.shared
    @ObservedObject var llmService = LLMService.shared

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $settingsVM.settings.llmEnabled) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(.purple)
                        Text("Enable AI-Generated Messages")
                    }
                }
                .tint(.purple)

                if settingsVM.settings.llmEnabled {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Tone:")
                            .font(.subheadline)
                        HStack(spacing: 8) {
                            ForEach(LLMTone.allCases) { tone in
                                let isSelected = settingsVM.settings.llmTone == tone
                                Button(action: { settingsVM.settings.llmTone = tone }) {
                                    HStack(spacing: 5) {
                                        Image(systemName: tone.icon)
                                            .font(.caption)
                                        Text(tone.displayName)
                                            .font(.caption.weight(.medium))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(isSelected ? tone.tintColor : tone.tintColor.opacity(0.1))
                                    )
                                    .foregroundStyle(isSelected ? .white : tone.tintColor)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            if settingsVM.settings.llmEnabled {
                Section("Prompt") {
                    TextEditor(text: $settingsVM.settings.localizedCustomPrompt)
                        .font(.body)
                        .frame(minHeight: 60, maxHeight: 120)
                        .scrollContentBackground(.hidden)

                    Text("Customize how reminder messages are written — e.g. \"Write reminders as if you're a pirate\" or \"Keep it under 10 words and very direct\".")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if settingsVM.settings.llmEnabled {
                Section("Prompt Preview") {
                    let tone = settingsVM.settings.llmTone
                    let custom = settingsVM.settings.localizedCustomPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
                    let previewPrompt = custom.isEmpty ? AppLanguage.localized("(no custom prompt)") : custom
                    let reminders = AppLanguage.localized("[Take a Break / Check Posture / Stand or Sit]")

                    VStack(alignment: .leading, spacing: 8) {
                        Text("System Instructions")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("You are a notification message generator. Output ONLY the notification text itself — nothing else. Never include preamble, quotes, emojis, hashtags, or labels. 1-2 sentences max, under 120 characters. Be \(tone.promptDescription).")
                            .font(.caption)
                            .foregroundStyle(.primary)

                        Divider()

                        Text("User Prompt (per notification)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(LLMService.prompt(customPrompt: previewPrompt, reminder: reminders))
                            .font(.caption)
                            .foregroundStyle(.primary)
                    }
                    .padding(.vertical, 4)
                }
            }

            if settingsVM.settings.llmEnabled {
                Section("On-Device Model") {
                    modelStatusView

                    Button("Refresh Status") {
                        llmService.checkAvailability()
                    }
                }
            }

            Section {
                Text("AI messages use Apple Intelligence on-device model. No data leaves your Mac. When unavailable, built-in messages are used instead.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder
    private var modelStatusView: some View {
        switch llmService.modelState {
        case .available:
            Label("Apple Intelligence model ready", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)

        case .unavailable(let reason):
            VStack(alignment: .leading, spacing: 4) {
                Label("Model unavailable", systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red)
                Text(reason)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

        case .checking:
            Label("Checking availability...", systemImage: "ellipsis.circle")
                .foregroundStyle(.secondary)
        }
    }
}
