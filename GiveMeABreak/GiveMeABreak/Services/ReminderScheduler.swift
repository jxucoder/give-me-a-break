import Foundation
import os.log

@MainActor
final class ReminderScheduler: ObservableObject {
    static let shared = ReminderScheduler()

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.givemeabreak.app", category: "ReminderScheduler")
    private static let snapshotKey = "timerSnapshots"

    struct TimerState {
        var isActive: Bool = false
        var isPaused: Bool = false
        var fireDate: Date?
        var timer: Timer?
        var intervalMinutes: Int = 0
        var isSnoozed = false
        var remainingWhenPaused: TimeInterval?

        func remainingAfterIntervalChange(_ remaining: TimeInterval, to newInterval: Int) -> TimeInterval {
            guard !isSnoozed, intervalMinutes != newInterval else { return remaining }
            let oldDuration = TimeInterval(intervalMinutes) * 60
            let newDuration = TimeInterval(newInterval) * 60
            // Keep an overdue remainder signed so later edits still preserve the elapsed time.
            return newDuration - max(0, oldDuration - remaining)
        }
    }

    private struct TimerSnapshot: Codable {
        var fireDate: Date?
        var intervalMinutes: Int
        var isPaused: Bool
        var remainingWhenPaused: TimeInterval?
        var isSnoozed: Bool?
    }

    @Published var timerStates: [ReminderType: TimerState] = [:]

    /// Global pause is derived: true when every enabled timer is paused.
    var isPaused: Bool {
        let active = timerStates.values.filter { $0.isActive || $0.isPaused }
        guard !active.isEmpty else { return false }
        return active.allSatisfy { $0.isPaused }
    }

    private var notificationService: NotificationService { NotificationService.shared }
    private var overlayManager: OverlayManager { OverlayManager.shared }
    private var llmService: LLMService { LLMService.shared }
    private var activityTokens: [NSObjectProtocol] = []
    private var deliveryTasks: [ReminderType: Task<Void, Never>] = [:]

    private let deliveryClock = ContinuousClock()
    private let coalescingGap: Duration = .seconds(120)
    private var nextDeliveryTime: ContinuousClock.Instant?

    private var pendingDeliveryDeadline: ContinuousClock.Instant? {
        guard let nextDeliveryTime, nextDeliveryTime > deliveryClock.now else { return nil }
        return nextDeliveryTime
    }

    private init() {
        for type in ReminderType.allCases {
            timerStates[type] = TimerState()
        }
        restoreSnapshots()
        activityTokens = SystemActivity.startObserving { [weak self] in
            self?.handleSystemResume()
        }
    }

    // MARK: - Public API

    func configure(with settings: AppSettings) {
        for type in ReminderType.allCases {
            let reminderSettings = settings.reminderSettings(for: type)

            guard reminderSettings.enabled else {
                cancelDelivery(for: type)
                stopTimer(for: type)
                continue
            }

            let interval = max(1, reminderSettings.intervalMinutes)
            var state = timerStates[type] ?? TimerState()

            if state.isPaused {
                guard state.intervalMinutes != interval else { continue }
                let remaining = state.remainingWhenPaused ?? TimeInterval(state.intervalMinutes) * 60
                state.remainingWhenPaused = state.remainingAfterIntervalChange(remaining, to: interval)
                state.intervalMinutes = interval
                timerStates[type] = state
                persistSnapshots()
                continue
            }

            if state.isActive,
               state.timer != nil,
               state.intervalMinutes == interval {
                continue
            }

            if let remaining = state.fireDate?.timeIntervalSinceNow, state.isActive || remaining > 0 {
                let delay = state.remainingAfterIntervalChange(remaining, to: interval)
                scheduleNext(for: type, delay: delay, intervalMinutes: interval, isSnoozed: state.isSnoozed)
            } else {
                startTimer(for: type, intervalMinutes: interval)
            }
        }
    }

    // MARK: - Per-Timer Pause / Resume

    func pause(type: ReminderType) {
        guard var state = timerStates[type], state.isActive, !state.isPaused else { return }
        cancelDelivery(for: type)
        state.timer?.invalidate()
        state.timer = nil
        state.isPaused = true
        state.isActive = false
        state.remainingWhenPaused = state.fireDate?.timeIntervalSinceNow ?? 0
        timerStates[type] = state
        persistSnapshots()
    }

    func resume(type: ReminderType, settings: AppSettings) {
        let reminderSettings = settings.reminderSettings(for: type)
        guard let state = timerStates[type], state.isPaused, reminderSettings.enabled else { return }
        let interval = max(1, reminderSettings.intervalMinutes)
        let remaining = state.remainingWhenPaused ?? TimeInterval(state.intervalMinutes) * 60
        let delay = state.remainingAfterIntervalChange(remaining, to: interval)
        scheduleNext(for: type, delay: delay, intervalMinutes: interval, isSnoozed: state.isSnoozed)
    }

    func isPaused(for type: ReminderType) -> Bool {
        timerStates[type]?.isPaused ?? false
    }

    func pauseAll() {
        for type in ReminderType.allCases {
            pause(type: type)
        }
    }

    func resumeAll(with settings: AppSettings) {
        for type in ReminderType.allCases {
            resume(type: type, settings: settings)
        }
    }

    func skipNext(for type: ReminderType, settings: AppSettings) {
        let reminderSettings = settings.reminderSettings(for: type)
        guard reminderSettings.enabled else { return }
        cancelDelivery(for: type)
        startTimer(for: type, intervalMinutes: reminderSettings.intervalMinutes)
    }

    /// Delay this reminder and use it as the next fire, instead of stacking a one-off ping.
    func snooze(type: ReminderType, minutes: Int) {
        let reminderSettings = SettingsViewModel.shared.settings.reminderSettings(for: type)
        guard reminderSettings.enabled else { return }
        cancelDelivery(for: type)
        overlayManager.dismiss()
        scheduleNext(
            for: type,
            delay: TimeInterval(max(1, minutes)) * 60,
            intervalMinutes: reminderSettings.intervalMinutes,
            isSnoozed: true
        )
    }

    /// User handled the reminder — restart the full interval.
    func markDone(type: ReminderType) {
        let settings = SettingsViewModel.shared.settings
        guard settings.reminderSettings(for: type).enabled else { return }
        overlayManager.dismiss()
        skipNext(for: type, settings: settings)
    }

    func timeRemaining(for type: ReminderType) -> TimeInterval? {
        guard let state = timerStates[type] else { return nil }

        if state.isPaused {
            return state.remainingWhenPaused.map { max(0, $0) }
        }

        guard let fireDate = state.fireDate else { return nil }
        let remaining = fireDate.timeIntervalSinceNow
        return remaining > 0 ? remaining : nil
    }

    // MARK: - Timer Management

    private func startTimer(for type: ReminderType, intervalMinutes: Int) {
        scheduleNext(for: type, delay: TimeInterval(max(1, intervalMinutes)) * 60, intervalMinutes: intervalMinutes)
    }

    private func scheduleNext(for type: ReminderType, delay: TimeInterval, intervalMinutes: Int, isSnoozed: Bool = false) {
        timerStates[type]?.timer?.invalidate()

        let interval = max(1, intervalMinutes)
        let fireDate = Date().addingTimeInterval(delay)
        let timer = Timer(timeInterval: max(0.05, delay), repeats: false) { [weak self] timer in
            Task { @MainActor [weak self] in
                guard let self, self.timerStates[type]?.timer === timer else { return }
                self.startTimer(for: type, intervalMinutes: interval)
                self.timerFired(for: type)
            }
        }
        RunLoop.main.add(timer, forMode: .common)

        timerStates[type] = TimerState(
            isActive: true,
            fireDate: fireDate,
            timer: timer,
            intervalMinutes: interval,
            isSnoozed: isSnoozed
        )
        persistSnapshots()
    }

    private func stopTimer(for type: ReminderType) {
        guard let state = timerStates[type], state.isActive || state.isPaused || state.fireDate != nil else { return }
        state.timer?.invalidate()
        timerStates[type] = TimerState()
        persistSnapshots()
    }

    private func cancelDelivery(for type: ReminderType) {
        deliveryTasks[type]?.cancel()
        deliveryTasks[type] = nil
    }

    private func timerFired(for type: ReminderType) {
        cancelDelivery(for: type)
        deliveryTasks[type] = Task { @MainActor [weak self] in
            guard let self else { return }

            while !Task.isCancelled, let deadline = self.pendingDeliveryDeadline {
                try? await self.deliveryClock.sleep(until: deadline)
            }

            guard !Task.isCancelled else { return }

            let settings = SettingsViewModel.shared.settings
            guard self.canDeliverScheduledReminder(type, settings: settings) else { return }

            let isStanding = settings.isStanding
            let message: String
            if settings.llmEnabled && self.llmService.isModelReady {
                message = await self.llmService.generateMessage(
                    for: type,
                    tone: settings.llmTone,
                    customPrompt: settings.localizedCustomPrompt,
                    isStanding: isStanding
                )
            } else {
                message = type.fallbackMessage(isStanding: isStanding)
            }

            await self.deliverReminder(type: type, message: message, isScheduled: true)
        }
    }

    private func canDeliverScheduledReminder(_ type: ReminderType, settings: AppSettings) -> Bool {
        guard settings.reminderSettings(for: type).enabled, !isPaused(for: type) else { return false }
        let threshold = TimeInterval(max(1, settings.idleThresholdMinutes)) * 60
        if settings.skipWhenIdle && !SystemActivity.isUserPresent(idleThreshold: threshold) {
            Self.logger.info("Skipping \(type.rawValue, privacy: .public) reminder — user idle or screen locked")
            return false
        }
        return true
    }

    private func deliverReminder(type: ReminderType, message: String, isScheduled: Bool) async {
        while !Task.isCancelled {
            if isScheduled, let deadline = pendingDeliveryDeadline {
                try? await deliveryClock.sleep(until: deadline)
                continue
            }

            let settings = SettingsViewModel.shared.settings
            let mode = await deliveryMode(for: settings.reminderSettings(for: type).displayMode)
            guard !Task.isCancelled else { return }

            if isScheduled {
                // Authorization and message generation both suspend, so claim the slot at delivery.
                if pendingDeliveryDeadline != nil { continue }
                guard canDeliverScheduledReminder(type, settings: SettingsViewModel.shared.settings) else { return }
                nextDeliveryTime = deliveryClock.now.advanced(by: coalescingGap)
                if type == .standSit {
                    SettingsViewModel.shared.settings.isStanding.toggle()
                }
            }

            presentReminder(type: type, message: message, mode: mode, settings: settings)
            return
        }
    }

    private func deliveryMode(for mode: ReminderDisplayMode) async -> ReminderDisplayMode {
        if mode == .notification {
            let status = await notificationService.authorizationStatus()
            if status == .denied || status == .notDetermined {
                return .banner
            }
        }
        return mode
    }

    private func presentReminder(type: ReminderType, message: String, mode: ReminderDisplayMode, settings: AppSettings) {
        switch mode {
        case .notification:
            notificationService.sendReminder(type: type, message: message, playSound: settings.playSounds)
        case .banner, .fullscreen:
            overlayManager.showOverlay(
                type: type,
                message: message,
                mode: mode,
                dismissSeconds: settings.overlayDismissSeconds,
                playSound: settings.playSounds
            )
        }
    }

    func triggerTestNotification(type: ReminderType, settings: AppSettings) {
        cancelDelivery(for: type)
        deliveryTasks[type] = Task { @MainActor [weak self] in
            guard let self else { return }
            let isStanding = settings.isStanding
            let message: String
            if settings.llmEnabled && self.llmService.isModelReady {
                message = await self.llmService.generateMessage(
                    for: type,
                    tone: settings.llmTone,
                    customPrompt: settings.localizedCustomPrompt,
                    isStanding: isStanding
                )
            } else {
                message = type.fallbackMessage(isStanding: isStanding)
            }
            await self.deliverReminder(type: type, message: message, isScheduled: false)
        }
    }

    // MARK: - Sleep / lock resume

    func handleSystemResume() {
        let settings = SettingsViewModel.shared.settings
        for type in ReminderType.allCases {
            guard settings.reminderSettings(for: type).enabled else { continue }
            guard let state = timerStates[type], !state.isPaused else { continue }
            let interval = state.intervalMinutes > 0
                ? state.intervalMinutes
                : settings.reminderSettings(for: type).intervalMinutes

            if let fireDate = state.fireDate, fireDate.timeIntervalSinceNow > 1 {
                scheduleNext(for: type, delay: fireDate.timeIntervalSinceNow, intervalMinutes: interval, isSnoozed: state.isSnoozed)
            } else if state.isActive || state.fireDate != nil {
                startTimer(for: type, intervalMinutes: interval)
            }
        }
    }

    // MARK: - Persistence

    private func persistSnapshots() {
        var snapshots: [String: TimerSnapshot] = [:]
        for (type, state) in timerStates {
            guard state.isActive || state.isPaused else { continue }
            snapshots[type.rawValue] = TimerSnapshot(
                fireDate: state.fireDate,
                intervalMinutes: state.intervalMinutes,
                isPaused: state.isPaused,
                remainingWhenPaused: state.remainingWhenPaused,
                isSnoozed: state.isSnoozed ? true : nil
            )
        }
        if let data = try? JSONEncoder().encode(snapshots) {
            UserDefaults.standard.set(data, forKey: Self.snapshotKey)
        }
    }

    private func restoreSnapshots() {
        guard let data = UserDefaults.standard.data(forKey: Self.snapshotKey),
              let snapshots = try? JSONDecoder().decode([String: TimerSnapshot].self, from: data) else {
            return
        }

        for type in ReminderType.allCases {
            guard let snapshot = snapshots[type.rawValue] else { continue }
            timerStates[type] = TimerState(
                isActive: false,
                isPaused: snapshot.isPaused,
                fireDate: snapshot.fireDate,
                intervalMinutes: snapshot.intervalMinutes,
                isSnoozed: snapshot.isSnoozed ?? false,
                remainingWhenPaused: snapshot.remainingWhenPaused
            )
        }
    }
}
