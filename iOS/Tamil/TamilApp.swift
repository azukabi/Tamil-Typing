// Tamil for iPhone / iPad: a native web view around the shared offline page (bundled "web" folder).
import SwiftUI
import UIKit
import WebKit

@main
struct TamilApp: App {
    var body: some Scene { WindowGroup { WebView().ignoresSafeArea() } }
}

struct WebView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> WebViewController { WebViewController() }
    func updateUIViewController(_ vc: WebViewController, context: Context) {}
}

final class WebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private var web: WKWebView!

    override func loadView() {
        let bg = UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(red: 0x12/255, green: 0x15/255, blue: 0x13/255, alpha: 1)
            : UIColor(red: 0xF4/255, green: 0xF5/255, blue: 0xF2/255, alpha: 1) }
        let cfg = WKWebViewConfiguration()
        cfg.setURLSchemeHandler(WebFiles(), forURLScheme: WebFiles.scheme)
        cfg.allowsInlineMediaPlayback = true
        cfg.dataDetectorTypes = []
        web = WKWebView(frame: .zero, configuration: cfg)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsLinkPreview = false
        web.isOpaque = false
        web.backgroundColor = bg
        web.scrollView.backgroundColor = bg
        web.scrollView.contentInsetAdjustmentBehavior = .never // the page handles the safe areas itself
        web.scrollView.bounces = false
        view = web
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        web.load(URLRequest(url: WebFiles.start))
    }
    // iOS itself still asks once (NSMicrophoneUsageDescription); this only skips WebKit's second question.
    func webView(_ w: WKWebView, requestMediaCapturePermissionFor o: WKSecurityOrigin, initiatedByFrame f: WKFrameInfo,
                 type: WKMediaCaptureType, decisionHandler h: @escaping (WKPermissionDecision) -> Void) {
        h(type == .microphone && o.protocol == WebFiles.scheme ? .grant : .deny)
    }
    func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage msg: String, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping (Bool) -> Void) {
        let ac = UIAlertController(title: nil, message: msg, preferredStyle: .alert)
        ac.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in done(false) })
        ac.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in done(true) })
        present(ac, animated: true)
    }
    // If iOS kills the web process in the background, reload instead of showing a blank screen.
    func webViewWebContentProcessDidTerminate(_ w: WKWebView) { w.reload() }
}
