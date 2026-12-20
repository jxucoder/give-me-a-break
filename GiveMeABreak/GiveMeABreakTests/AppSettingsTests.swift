import XCTest
import WebKit
@testable import Give_Me_A_Break

final class AppSettingsTests: XCTestCase {
    func testLoadNilReturnsDefaults() {
        let settings = AppSettings.load(from: nil)
        XCTAssertEqual(settings, .default)
        XCTAssertTrue(settings.skipWhenIdle)
        XCTAssertFalse(settings.showInDock)
    }

    func testLoadLegacyJSONFillsNewKeys() throws {
        let legacy = """
        {
          "launchAtLogin": true,
          "playSounds": false,
          "llmEnabled": false,
          "llmTone": "friendly",
          "customPrompt": "Be brief.",
          "overlayDismissSeconds": 20,
          "reminders": {
            "break": { "enabled": false, "intervalMinutes": 45 }
          }
        }
        """.data(using: .utf8)

        let settings = AppSettings.load(from: legacy)
        XCTAssertTrue(settings.launchAtLogin)
        XCTAssertFalse(settings.playSounds)
        XCTAssertEqual(settings.overlayDismissSeconds, 20)
        XCTAssertFalse(settings.reminderSettings(for: .breakReminder).enabled)
        XCTAssertEqual(settings.reminderSettings(for: .breakReminder).intervalMinutes, 45)
        XCTAssertEqual(settings.reminderSettings(for: .breakReminder).displayMode, .notification)
        XCTAssertTrue(settings.reminderSettings(for: .posture).enabled)
        XCTAssertTrue(settings.skipWhenIdle)
        XCTAssertEqual(settings.idleThresholdMinutes, 5)
        XCTAssertFalse(settings.showInDock)
    }

    func testLoadCorruptJSONReturnsDefaults() {
        let settings = AppSettings.load(from: Data("not-json".utf8))
        XCTAssertEqual(settings, .default)
    }

    func testRoundTripPreservesNewFields() throws {
        var settings = AppSettings.default
        settings.showInDock = true
        settings.skipWhenIdle = false
        settings.idleThresholdMinutes = 12
        settings.isStanding = true
        settings.useCompanions = false
        settings.setPreviewInterval()

        let data = try JSONEncoder().encode(settings)
        let decoded = AppSettings.load(from: data)
        XCTAssertEqual(decoded.showInDock, true)
        XCTAssertEqual(decoded.skipWhenIdle, false)
        XCTAssertEqual(decoded.idleThresholdMinutes, 12)
        XCTAssertEqual(decoded.isStanding, true)
        XCTAssertFalse(decoded.useCompanions)
    }
}

private extension AppSettings {
    mutating func setPreviewInterval() {
        var reminder = reminderSettings(for: .breakReminder)
        reminder.intervalMinutes = 25
        reminders[ReminderType.breakReminder.rawValue] = reminder
    }
}

final class CompanionTests: XCTestCase {
    func testRejectsUnverifiedThemeAndInvalidCodes() throws {
        XCTAssertFalse(CompanionTheme.verified(Data("<html/>".utf8)))
        let suffix = ":1700000000:" + String(repeating: "a", count: 64)
        for prefix in ["", "foo@host", "a.b", "sub/path", "localhost#"] {
            XCTAssertThrowsError(try CompanionTheme.request(code: prefix + suffix))
        }
        let request = try CompanionTheme.request(code: "example" + suffix)
        XCTAssertEqual(request.url?.absoluteString, "https://give-me-a-break-themes.example.workers.dev/v1/companions")
        XCTAssertNotNil(request.value(forHTTPHeaderField: "Authorization"))
    }

    @MainActor
    func testLocalCompanionPreview() async throws {
        guard CompanionTheme.scene() != nil, SettingsViewModel.shared.settings.useCompanions else {
            throw XCTSkip("Private scene is not installed or enabled")
        }
        let manager = OverlayManager.shared
        manager.previewCompanions()
        defer { manager.dismiss() }
        func findWeb(_ view: NSView) -> WKWebView? {
            if let web = view as? WKWebView { return web }
            for child in view.subviews {
                if let web = findWeb(child) { return web }
            }
            return nil
        }
        try await Task.sleep(for: .seconds(1))
        let web = try XCTUnwrap(NSApp.windows.compactMap { $0.contentView.flatMap(findWeb) }.first)
        for _ in 0..<50 {
            if try await web.evaluateJavaScript("!!window.ready") as? Bool == true { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        let active = try await web.evaluateJavaScript("""
            !!window.ready && !!document.querySelector('canvas')?.getContext('webgl2')
            && getComputedStyle(document.querySelector('nav')).display === 'none'
            && typeof document.querySelector('main').onpointerdown === 'function'
            && typeof document.querySelector('main').onpointermove === 'function'
            """)
        XCTAssertEqual(active as? Bool, true)
        let panel = try XCTUnwrap(web.window as? CompanionPanel)
        let screen = try XCTUnwrap(panel.screen)
        XCTAssertFalse(panel.isOpaque)
        XCTAssertFalse(panel.hasShadow)
        XCTAssertEqual(panel.frame.minY, screen.frame.minY, accuracy: 1)
        XCTAssertEqual(web.frame.height, web.frame.width / 1.8, accuracy: 2)
        try await Task.sleep(for: .milliseconds(1350))
        let hit = try await web.evaluateJavaScript("""
            [window.stagePointer(0.01, 0.02), window.stagePointer(0.27, 0.64),
             window.stagePointer(0.72, 0.64), document.querySelectorAll("video").length === 0]
            """)
        XCTAssertEqual(hit as? [Bool], [false, true, true, true])
        let before = try await web.takeSnapshot(configuration: nil)
        let bitmap = try XCTUnwrap(NSBitmapImageRep(data: try XCTUnwrap(before.tiffRepresentation)))
        XCTAssertEqual(bitmap.colorAt(x: 2, y: 2)?.alphaComponent, 0)
        XCTAssertGreaterThan(bitmap.colorAt(x: bitmap.pixelsWide / 4, y: bitmap.pixelsHigh * 2 / 3)?.alphaComponent ?? 0, 0.95)
        _ = try await web.evaluateJavaScript("""
            const hostNode = document.querySelector("main");
            hostNode.dispatchEvent(new PointerEvent("pointermove", {clientX: 313, clientY: 70}));
            hostNode.dispatchEvent(new PointerEvent("pointerdown"));
            """)
        try await Task.sleep(for: .milliseconds(350))
        let snapshot = try await web.takeSnapshot(configuration: nil)
        XCTAssertNotEqual(before.tiffRepresentation, snapshot.tiffRepresentation)
        manager.dismiss()
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNil(manager.companionScene)
        XCTAssertNil(web.window)
    }
}
