import AppKit
import SwiftUI
import os.log

@MainActor
final class OverlayManager: ObservableObject {
    static let shared = OverlayManager()

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.givemeabreak.app", category: "OverlayManager")
    private static let escapeKeyCode: UInt16 = 53

    @Published var isShowing = false
    @Published var isVisible = false
    @Published var currentType: ReminderType?
    @Published var currentMessage: String = ""
    @Published var currentMode: ReminderDisplayMode = .banner
    @Published var secondsRemaining: Int = 30

    private(set) var companionScene: Data?
    private(set) var isPreview = false
    private var presentationID = UUID()
    private var panels: [NSPanel] = []
    private var companions: [CompanionPanel] = []
    private var countdownTimer: Timer?
    private var keyMonitor: Any?

    private init() {}

    func previewCompanions() {
        if isShowing {
            if isPreview { dismiss() }
            return
        }
        showOverlay(type: .breakReminder, message: "Take a moment to rest your eyes.",
                    mode: .banner, dismissSeconds: SettingsViewModel.shared.settings.overlayDismissSeconds,
                    playSound: false, preview: true)
    }

    func showOverlay(type: ReminderType, message: String, mode: ReminderDisplayMode, dismissSeconds: Int, playSound: Bool, preview: Bool = false) {
        tearDown(animated: false)

        let id = presentationID
        isPreview = preview
        let model = SettingsViewModel.shared
        if mode != .notification && model.settings.useCompanions && model.hasCompanions {
            companionScene = CompanionTheme.scene()
        }
        currentType = type
        currentMessage = message
        currentMode = mode
        secondsRemaining = dismissSeconds
        isShowing = true

        if playSound {
            NSSound.beep()
        }

        let screens: [NSScreen]
        switch mode {
        case .banner:
            screens = [Self.screenUnderMouse()].compactMap { $0 }
        case .fullscreen:
            screens = NSScreen.screens
        case .notification:
            isShowing = false
            return
        }

        guard !screens.isEmpty else {
            Self.logger.error("No screen available for overlay")
            isShowing = false
            currentType = nil
            currentMessage = ""
            return
        }

        for screen in screens {
            if preview && companionScene != nil { continue }
            let overlayView = OverlayView(manager: self)
            let panel = NSPanel(
                contentRect: .zero,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = mode == .banner
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.isMovableByWindowBackground = false
            panel.contentView = NSHostingView(rootView: overlayView)

            switch mode {
            case .banner:
                panel.level = .floating
                let width: CGFloat = 420
                let height: CGFloat = 180
                let edge = CompanionPanel.bounds(on: screen.frame)
                let x = companionScene == nil ? screen.frame.midX - width / 2 : edge.maxX - width
                let y = companionScene == nil ? screen.frame.maxY - height - 60 : edge.maxY - 8
                panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
            case .fullscreen:
                panel.level = .screenSaver
                panel.setFrame(screen.frame, display: true)
            case .notification:
                continue
            }

            panel.alphaValue = 1
            panel.orderFrontRegardless()
            panels.append(panel)
        }

        if let scene = companionScene {
            for screen in screens {
                let pet = CompanionPanel(screen: screen, scene: scene, fullscreen: mode == .fullscreen) { [weak self] in
                    guard let self, self.presentationID == id else { return }
                    self.stopCompanions()
                    if self.isPreview { self.dismiss() }
                }
                companions.append(pet)
                pet.orderFrontRegardless()
            }
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == Self.escapeKeyCode {
                Task { @MainActor in
                    OverlayManager.shared.dismiss()
                }
                return nil
            }
            return event
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            guard self.presentationID == id else { return }
            withAnimation(.easeOut(duration: 0.3)) {
                self.isVisible = true
            }
            self.startCountdown()
        }
    }

    func dismiss() {
        tearDown(animated: true)
    }

    private func stopCompanions() {
        companions.forEach { $0.stop() }
        companions.removeAll()
        companionScene = nil
    }

    private func tearDown(animated: Bool) {
        presentationID = UUID()
        let id = presentationID
        countdownTimer?.invalidate()
        countdownTimer = nil

        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }

        let finish: @MainActor @Sendable () -> Void = { [weak self] in
            guard let self, self.presentationID == id else { return }
            self.stopCompanions()
            for panel in self.panels {
                panel.orderOut(nil)
                panel.contentView = nil
            }
            self.panels = []
            self.isShowing = false
            self.isVisible = false
            self.currentType = nil
            self.currentMessage = ""
        }

        if animated && isShowing {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.21
                for pet in companions {
                    pet.animator().alphaValue = 0
                }
            }
            withAnimation(.easeIn(duration: 0.2)) {
                isVisible = false
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: finish)
        } else {
            finish()
        }
    }

    private func startCountdown() {
        countdownTimer?.invalidate()
        let id = presentationID
        countdownTimer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.presentationID == id else { return }
                self.secondsRemaining -= 1
                if self.secondsRemaining <= 0 {
                    self.dismiss()
                }
            }
        }
        RunLoop.main.add(countdownTimer!, forMode: .common)
    }

    private static func screenUnderMouse() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
    }
}
