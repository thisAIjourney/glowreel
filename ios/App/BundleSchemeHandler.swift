import WebKit

/// Serves the studio's own files out of the app bundle.
final class BundleSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "glowreel"
    static let home = URL(string: "glowreel://app/index.html")!
    private static let allowed = ["index.html": "text/html; charset=utf-8", "drops.json": "application/json"]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return task.didFailWithError(URLError(.badURL)) }
        let name = url.lastPathComponent
        guard let type = Self.allowed[name], let root = Bundle.main.resourceURL,
              let data = try? Data(contentsOf: root.appendingPathComponent("Web").appendingPathComponent(name)),
              let res = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                        headerFields: ["Content-Type": type, "Content-Length": String(data.count)])
        else { return task.didFailWithError(URLError(.fileDoesNotExist)) }
        task.didReceive(res)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
