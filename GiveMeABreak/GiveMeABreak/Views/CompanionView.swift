import SwiftUI
import WebKit

/// A separate panel keeps the transparent part of the scene click-through,
/// without forwarding clicks through the native reminder controls.
@MainActor
final class CompanionPanel: NSPanel, WKNavigationDelegate {
    private let web: WKWebView
    private var tracking: Timer?
    private var pending = false
    private var lastPoint: NSPoint?
    private let failed: () -> Void
    private var stopped = false

    static func bounds(on screen: NSRect) -> NSRect {
        let width = min(420, screen.width * 0.42, screen.height * 0.56)
        return NSRect(x: screen.maxX - width - 16, y: screen.minY,
                      width: width, height: width / 1.8)
    }

    init(screen: NSScreen, scene: Data, fullscreen: Bool, failed: @escaping () -> Void) {
        self.failed = failed
        let rect = Self.bounds(on: screen.frame)
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let scripts = config.userContentController
        scripts.addUserScript(WKUserScript(source: "window.desktopOverlay = true;",
                                          injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let css = """
        const style = document.createElement('style');
        style.textContent = 'html,body,main{margin:0;background:transparent!important;overflow:hidden} main{width:100vw;height:100vh} nav,#status,main:before{display:none!important}';
        document.head.appendChild(style);
        window.dispatchEvent(new Event('resize'));
        """
        scripts.addUserScript(WKUserScript(source: css, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        web = WKWebView(frame: NSRect(origin: .zero, size: rect.size), configuration: config)
        super.init(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovableByWindowBackground = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        level = fullscreen ? .screenSaver : .statusBar
        ignoresMouseEvents = true
        acceptsMouseMovedEvents = true
        web.underPageBackgroundColor = .clear
        #if !APP_STORE
        web.setValue(false, forKey: "drawsBackground")
        #endif
        web.navigationDelegate = self
        contentView = web
        web.load(scene, mimeType: "text/html", characterEncodingName: "utf-8",
                 baseURL: URL(string: "about:blank")!)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webView.callAsyncJavaScript("""
            for (let i = 0; i < 80 && !window.ready; ++i)
                await new Promise(resolve => setTimeout(resolve, 100));
            return !!window.ready && typeof window.stagePointer === 'function';
            """, arguments: [:], in: nil, in: .page) { [weak self] result in
            guard let self, !self.stopped else { return }
            guard case .success(let value) = result, value as? Bool == true else {
                self.failed()
                return
            }
            let timer = Timer(timeInterval: 1.0 / 24, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in self?.updatePointer() }
            }
            self.tracking = timer
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func updatePointer() {
        guard !pending, !stopped else { return }
        let point = NSEvent.mouseLocation
        let inside = frame.contains(point)
        if !inside { ignoresMouseEvents = true }
        guard inside || point != lastPoint else { return }
        lastPoint = point
        pending = true
        let x = (point.x - frame.minX) / frame.width
        let y = (frame.maxY - point.y) / frame.height
        web.callAsyncJavaScript("return window.stagePointer(x, y)", arguments: ["x": x, "y": y],
                                in: nil, in: .page) { [weak self] result in
            guard let self, !self.stopped else { return }
            self.pending = false
            if case .success(let hit) = result {
                self.ignoresMouseEvents = !inside || hit as? Bool != true
            } else {
                self.ignoresMouseEvents = true
            }
        }
    }

    func stop() {
        stopped = true
        tracking?.invalidate()
        tracking = nil
        ignoresMouseEvents = true
        web.navigationDelegate = nil
        web.stopLoading()
        web.loadHTMLString("", baseURL: nil)
        orderOut(nil)
        contentView = nil
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { failed() }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { failed() }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { failed() }
}

#if !APP_STORE
struct CompanionSettings: View {
    @ObservedObject var model = SettingsViewModel.shared
    @State private var code = ""
    @State private var installing = false
    @State private var failed = false

    var body: some View {
        Section("Companions") {
            if model.hasCompanions {
                Toggle("Ginger & Maple", isOn: $model.settings.useCompanions)
                if model.settings.useCompanions {
                    Button("Preview on Desktop") { OverlayManager.shared.previewCompanions() }
                    Text("Choose Banner or Fullscreen in Reminders. Pets peek over the bottom edge of your screen. Move the pointer or click a pet.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            } else {
                HStack {
                    SecureField("Private theme code", text: $code)
                        .disabled(installing)
                    Button(installing ? "Installing…" : "Install") {
                        let token = code.trimmingCharacters(in: .whitespacesAndNewlines)
                        code = ""
                        failed = false
                        installing = true
                        Task {
                            defer { installing = false }
                            do {
                                try await CompanionTheme.install(code: token)
                                model.enableCompanions()
                            } catch { failed = true }
                        }
                    }.disabled(installing || code.isEmpty)
                }
                Text(failed ? "Installation failed. Check your connection and try a fresh code." :
                     "Optional download from Cloudflare. Uses a banner for Take a Break if set to notifications.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
#endif
