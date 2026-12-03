import Foundation
import Combine
import os.log

#if canImport(FoundationModels)
import FoundationModels
#endif

/// Generates varied reminder messages using Apple's on-device Foundation Models framework.
/// Falls back to built-in messages when the model cannot generate a reminder.
@MainActor
final class LLMService: ObservableObject {
    static let shared = LLMService()

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.givemeabreak.app", category: "LLMService")

    enum ModelState: Equatable {
        case available
        case unavailable(LocalizedStringResource)
        case checking
    }

    @Published var modelState: ModelState = .checking
    @Published var isGenerating: Bool = false

    private init() {
        checkAvailability()
    }

    // MARK: - Availability

    func checkAvailability() {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            let model = SystemLanguageModel.default

            switch model.availability {
            case .available:
                modelState = .available
            case .unavailable(.appleIntelligenceNotEnabled):
                modelState = .unavailable("Apple Intelligence is not enabled. Enable it in System Settings > Apple Intelligence & Siri.")
            case .unavailable(.modelNotReady):
                modelState = .unavailable("The on-device model is still loading. Try again shortly.")
            case .unavailable(.deviceNotEligible):
                modelState = .unavailable("This device does not support Apple Intelligence.")
            default:
                modelState = .unavailable("The on-device model is not available.")
            }
        } else {
            modelState = .unavailable("Requires macOS 26+ and Xcode 26. Built-in messages will be used.")
        }
        #else
        modelState = .unavailable("Requires macOS 26+ and Xcode 26. Built-in messages will be used.")
        #endif
    }

    var isModelReady: Bool {
        modelState == .available
    }

    // MARK: - Message Generation

    static var appLocale: Locale {
        AppLanguage.current.localeOverride ?? Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
    }

    static func instructions(for tone: LLMTone) -> String {
        let instructions = AppLanguage.localized("""
            You are a notification message generator. Output ONLY the notification text itself — nothing else. \
            Never include preamble like "Sure", "Here is", "Here's", or any conversational filler. \
            Never include quotes, emojis, hashtags, or labels. \
            1-2 sentences max, under 120 characters. Be \(tone.promptDescription).
            """)
        let locale = appLocale
        guard locale.language.languageCode?.identifier != "en" else { return instructions }
        let language = locale.localizedString(forIdentifier: locale.identifier) ?? locale.identifier
        let responseLanguage = AppLanguage.localized("Write in \(language).")
        return "\(instructions) \(responseLanguage)"
    }

    static func prompt(customPrompt: String, reminder: String) -> String {
        let custom = customPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let topic = AppLanguage.localized("The reminder type is: \(reminder). Output only the reminder text.")
        return "\(custom) \(topic)"
    }

    func generateMessage(for type: ReminderType, tone: LLMTone, customPrompt: String = "", isStanding: Bool = false) async -> String {
        #if canImport(FoundationModels)
        guard #available(macOS 26.0, *) else {
            return type.fallbackMessage(isStanding: isStanding)
        }

        guard modelState == .available else {
            return type.fallbackMessage(isStanding: isStanding)
        }

        isGenerating = true
        defer { isGenerating = false }

        let instructions = Self.instructions(for: tone)
        let prompt = Self.prompt(customPrompt: customPrompt, reminder: type.promptDescription(isStanding: isStanding))

        do {
            let session = LanguageModelSession {
                instructions
            }
            let response = try await session.respond(to: prompt)
            var text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)

            // Strip any conversational preamble the model may still produce.
            // Matches phrases like "Sure, here is", "Here's", "Of course!", etc.
            // followed by a separator, case-insensitively.
            let preamblePattern = #"^(sure[,!]?\s+|of course[,!]?\s+|certainly[,!]?\s+|here(?:'s| (?:is|you go))[:\s!]+)+"#
            if let range = text.range(of: preamblePattern, options: [.regularExpression, .caseInsensitive]) {
                text = String(text[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            }

            // Strip wrapping quotes
            if text.hasPrefix("\"") && text.hasSuffix("\"") && text.count > 2 {
                text = String(text.dropFirst().dropLast())
            }

            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty {
                return type.fallbackMessage(isStanding: isStanding)
            }
            return text
        } catch {
            Self.logger.error("Foundation Models error: \(error.localizedDescription)")
            return type.fallbackMessage(isStanding: isStanding)
        }
        #else
        return type.fallbackMessage(isStanding: isStanding)
        #endif
    }
}
