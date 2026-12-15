import AppKit
import WebKit

@MainActor
final class Renderer: NSObject, WKNavigationDelegate {
    let webView: WKWebView
    private var pageURL: URL?
    private var ready: CheckedContinuation<Void, Error>?
    private var timeout: Task<Void, Never>?
    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 900, height: 600), configuration: config)
        super.init()
        webView.navigationDelegate = self
    }
    func render(_ source: String) async throws -> Data {
        let tex = try Formula.normalize(source)
        let installedBundle = Bundle.main.resourceURL.flatMap { Bundle(url: $0.appendingPathComponent("TeXTap_TeXTap.bundle")) }
        guard let root = (installedBundle ?? Bundle.module).url(forResource: "Resources", withExtension: nil) else { throw FormulaError.render }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            ready = continuation
            timeout = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                guard !Task.isCancelled else { return }
                self?.finish(.failure(FormulaError.render))
            }
            let page = root.appendingPathComponent("index.html")
            pageURL = page.standardizedFileURL
            webView.loadFileURL(page, allowingReadAccessTo: root)
        }
        // Arguments are structured values, never interpolated into JavaScript or HTML.
        let value = try await webView.callAsyncJavaScript("return await window.renderFormula(tex);", arguments: ["tex": tex], in: nil, contentWorld: .page)
        guard let base64 = value as? String, let data = Data(base64Encoded: base64), NSImage(data: data) != nil else { throw FormulaError.render }
        return data
    }
    private func finish(_ result: Result<Void, Error>) {
        timeout?.cancel(); timeout = nil
        let continuation = ready; ready = nil
        continuation?.resume(with: result)
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { finish(.success(())) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { finish(.failure(FormulaError.render)) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { finish(.failure(FormulaError.render)) }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { finish(.failure(FormulaError.render)) }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let allowed = navigationAction.request.url?.standardizedFileURL == pageURL && navigationAction.request.url?.isFileURL == true && navigationAction.navigationType == .other
        decisionHandler(allowed ? .allow : .cancel)
    }
}
