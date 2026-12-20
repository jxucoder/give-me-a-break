import SwiftUI
import WebKit

struct CompanionView: NSViewRepresentable {
    let scene: Data
    let onFailure: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFailure) }

    func makeNSView(context: Context) -> WKWebView {
        let web = Self.makeWebView()
        web.navigationDelegate = context.coordinator
        web.load(scene, mimeType: "text/html", characterEncodingName: "utf-8",
                 baseURL: URL(string: "about:blank")!)
        return web
    }

    static func makeWebView() -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        let style = """
        const css = document.createElement('style');
        css.textContent = 'html,body{overflow:hidden} main{width:100vw;height:100vh} nav,#status{display:none}';
        document.head.appendChild(css);
        window.dispatchEvent(new Event('resize'));
        """
        config.userContentController.addUserScript(WKUserScript(
            source: style, injectionTime: .atDocumentEnd, forMainFrameOnly: true
        ))
        let web = WKWebView(frame: .zero, configuration: config)
        return web
    }

    func updateNSView(_ web: WKWebView, context: Context) {}

    static func dismantleNSView(_ web: WKWebView, coordinator: Coordinator) {
        web.navigationDelegate = nil
        web.stopLoading()
        web.loadHTMLString("", baseURL: nil)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let onFailure: () -> Void
        init(_ onFailure: @escaping () -> Void) { self.onFailure = onFailure }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // The module initializes its meshes asynchronously after the document loads.
            webView.callAsyncJavaScript("""
                for (let i = 0; i < 60 && !window.ready; ++i)
                    await new Promise(resolve => setTimeout(resolve, 100));
                return !!window.ready;
                """, arguments: [:], in: nil, in: .page) { [weak self, weak webView] result in
                guard let self, webView?.navigationDelegate === self else { return }
                guard case .success(let ready) = result, ready as? Bool == true else {
                    self.onFailure()
                    return
                }
            }
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { onFailure() }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { onFailure() }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { onFailure() }
    }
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
                    Button("Preview Banner") { OverlayManager.shared.previewCompanions() }
                    Text("Choose Banner or Fullscreen in Reminders. Move the pointer over the pets or tap to interact.")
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
