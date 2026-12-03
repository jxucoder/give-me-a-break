import Foundation
import SwiftUI

enum ReminderType: String, CaseIterable, Codable, Identifiable {
    case breakReminder = "break"
    case posture = "posture"
    case standSit = "standSit"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .breakReminder: return AppLanguage.localized("Take a Break")
        case .posture: return AppLanguage.localized("Check Posture")
        case .standSit: return AppLanguage.localized("Stand / Sit")
        }
    }

    var disableTitle: LocalizedStringResource {
        switch self {
        case .breakReminder: return "Disable Take a Break"
        case .posture: return "Disable Check Posture"
        case .standSit: return "Disable Stand / Sit"
        }
    }

    var icon: String {
        switch self {
        case .breakReminder: return "cup.and.saucer.fill"
        case .posture: return "figure.stand"
        case .standSit: return "arrow.up.arrow.down"
        }
    }

    var defaultIntervalMinutes: Int {
        switch self {
        case .breakReminder: return 60
        case .posture: return 15
        case .standSit: return 30
        }
    }

    var tintColor: Color {
        switch self {
        case .breakReminder: return .teal
        case .posture: return .purple
        case .standSit: return .orange
        }
    }

    var defaultEnabled: Bool { true }

    var fallbackMessages: [String] {
        switch self {
        case .breakReminder:
            return [
                AppLanguage.localized("Time for a break! Step away and rest your eyes."),
                AppLanguage.localized("Break time! Stretch your legs and grab some water."),
                AppLanguage.localized("You've been working hard — take a few minutes to recharge."),
                AppLanguage.localized("Your break reminder is here. A short walk does wonders!"),
                AppLanguage.localized("Hey, it's break time. Give your mind a rest!"),
                AppLanguage.localized("Take 5! Look away from the screen and breathe deeply."),
                AppLanguage.localized("Break o'clock! Stand up, stretch, and reset."),
                AppLanguage.localized("Reminder: short breaks boost productivity. Take one now!"),
            ]
        case .posture:
            return [
                AppLanguage.localized("Posture check! Sit up straight and relax your shoulders."),
                AppLanguage.localized("How's your posture? Roll your shoulders back."),
                AppLanguage.localized("Straighten up! Your back will thank you later."),
                AppLanguage.localized("Quick posture reminder: feet flat, back straight, shoulders relaxed."),
                AppLanguage.localized("Check in with your body — are you slouching?"),
                AppLanguage.localized("Posture alert! Lift your chin and align your spine."),
                AppLanguage.localized("Time for a posture reset. Sit tall and breathe."),
                AppLanguage.localized("Friendly nudge: unclench your jaw and fix your posture!"),
            ]
        case .standSit:
            return [
                AppLanguage.localized("Time to switch! If you're sitting, stand up. If standing, take a seat."),
                AppLanguage.localized("Alternate your position — your body needs the change."),
                AppLanguage.localized("Stand/sit switch! Keep your body moving throughout the day."),
                AppLanguage.localized("Position change reminder: variety keeps you comfortable."),
                AppLanguage.localized("Time to toggle! Switch between standing and sitting."),
                AppLanguage.localized("Your stand/sit timer went off. Make the switch!"),
                AppLanguage.localized("Keep things fresh — change your working position now."),
                AppLanguage.localized("Reminder: alternating positions reduces fatigue. Switch it up!"),
            ]
        }
    }

    var randomFallbackMessage: String {
        fallbackMessages.randomElement() ?? displayName
    }

    func fallbackMessage(isStanding: Bool = false) -> String {
        switch self {
        case .standSit:
            let standing = [
                AppLanguage.localized("Time to sit down and give your legs a rest."),
                AppLanguage.localized("You've been standing — sit down and reset."),
                AppLanguage.localized("Sit down for a while. Alternating positions reduces fatigue."),
                AppLanguage.localized("Switch to sitting. Your feet will thank you."),
            ]
            let sitting = [
                AppLanguage.localized("Time to stand up and change your working position."),
                AppLanguage.localized("You've been sitting — stand up and stretch."),
                AppLanguage.localized("Stand for a while. Alternating positions reduces fatigue."),
                AppLanguage.localized("Switch to standing. Keep your body moving."),
            ]
            return (isStanding ? standing : sitting).randomElement() ?? randomFallbackMessage
        default:
            return randomFallbackMessage
        }
    }

    /// Prompt fragment for LLM message generation
    var promptDescription: String {
        switch self {
        case .breakReminder:
            return AppLanguage.localized("taking a short break from work to rest eyes and stretch")
        case .posture:
            return AppLanguage.localized("checking and correcting sitting/standing posture")
        case .standSit:
            return AppLanguage.localized("switching between standing and sitting position at their desk")
        }
    }

    func promptDescription(isStanding: Bool) -> String {
        switch self {
        case .standSit:
            return isStanding
                ? AppLanguage.localized("sitting down after standing at their desk")
                : AppLanguage.localized("standing up after sitting at their desk")
        default:
            return promptDescription
        }
    }
}
