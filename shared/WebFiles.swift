// Serves the bundled "web" folder to the web view as tamil://app/… (used by the Mac and the iPhone app).
// A custom scheme, because file:// pages may not fetch files, start workers or use the microphone.
import Foundation
import WebKit

final class WebFiles: NSObject, WKURLSchemeHandler {
    static let scheme = "tamil"
    static let start = URL(string: "tamil://app/index.html")!
    private let root = Bundle.main.resourceURL!.appendingPathComponent("web").standardizedFileURL
    private let types = ["html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8", "mjs": "text/javascript; charset=utf-8",
                         "json": "application/json", "wasm": "application/wasm", "png": "image/png"]

    func webView(_ w: WKWebView, start task: WKURLSchemeTask) {
        let url = task.request.url!
        let file = root.appendingPathComponent(url.path).standardizedFileURL
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file, options: .alwaysMapped) else {
            task.didReceive(HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: nil)!)
            task.didFinish(); return
        }
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: [
            "Content-Type": types[file.pathExtension] ?? "application/octet-stream",
            "Content-Length": String(data.count), "Cache-Control": "no-store"])!)
        task.didReceive(data)
        task.didFinish()
    }
    func webView(_ w: WKWebView, stop task: WKURLSchemeTask) {}
}
