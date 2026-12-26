import SwiftUI
import UIKit
import WebKit

@main struct TamrinApp: App {
  var body: some Scene { WindowGroup { Web().ignoresSafeArea().preferredColorScheme(.dark) } }
}
struct Web: UIViewControllerRepresentable {
  func makeUIViewController(context: Context) -> WebVC { WebVC() }
  func updateUIViewController(_ vc: WebVC, context: Context) {}
}

/// One full-screen web view. The address comes from the build setting START_URL; without it nothing is loaded,
/// so a test build can never open the real page by accident.
final class WebVC: UIViewController, WKUIDelegate, WKNavigationDelegate {
  private let start = URL(string: (Bundle.main.object(forInfoDictionaryKey: "StartURL") as? String) ?? "").flatMap { $0.host == nil ? nil : $0 }
  private let dark = UIColor(red: 15/255, green: 17/255, blue: 21/255, alpha: 1)
  private let note = UIStackView()
  private let noteText = UILabel()
  private var web: WKWebView!
  private var triedCache = false

  override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = dark
    let c = WKWebViewConfiguration()
    c.allowsInlineMediaPlayback = true
    c.mediaTypesRequiringUserActionForPlayback = []
    c.preferences.javaScriptCanOpenWindowsAutomatically = true
    c.preferences.isElementFullscreenEnabled = true
    c.applicationNameForUserAgent = "TamrinApp/1.0"
    web = WKWebView(frame: .zero, configuration: c)
    web.uiDelegate = self; web.navigationDelegate = self
    web.isOpaque = false; web.backgroundColor = dark; web.scrollView.backgroundColor = dark
    web.scrollView.contentInsetAdjustmentBehavior = .never
    web.allowsLinkPreview = false
    web.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(web)

    noteText.numberOfLines = 0; noteText.textAlignment = .center; noteText.textColor = .white
    let again = UIButton(type: .system, primaryAction: UIAction(title: "دوباره") { [weak self] _ in self?.open() })
    note.axis = .vertical; note.spacing = 16; note.isHidden = true
    note.addArrangedSubview(noteText); note.addArrangedSubview(again)
    note.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(note)

    NSLayoutConstraint.activate([
      web.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
      web.leadingAnchor.constraint(equalTo: view.leadingAnchor), web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      note.centerYAnchor.constraint(equalTo: view.centerYAnchor), note.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
      note.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32)])
    open()
  }

  private func open() {
    guard let start else { say("آدرسی تنظیم نشده."); return }
    triedCache = false; note.isHidden = true; web.isHidden = false
    web.load(URLRequest(url: start, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 15))
  }
  private func say(_ t: String) { noteText.text = t; note.isHidden = false; web.isHidden = true }

  // No network: show the last saved copy, otherwise a retry button.
  private func failed(_ e: Error) {
    let n = e as NSError
    if n.code == NSURLErrorCancelled || (n.domain == "WebKitErrorDomain" && n.code == 102) { return }
    if !triedCache, let start { triedCache = true; web.load(URLRequest(url: start, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 15)); return }
    say("اینترنت وصل نیست.")
  }
  func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { failed(e) }
  func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { failed(e) }
  func webViewWebContentProcessDidTerminate(_ w: WKWebView) { w.reload() }

  // Only our own page lives in the app; everything else opens outside.
  func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler done: @escaping (WKNavigationActionPolicy) -> Void) {
    guard let u = a.request.url, let s = u.scheme?.lowercased() else { done(.cancel); return }
    let own = ["http", "https"].contains(s) && u.host == start?.host
    if a.targetFrame == nil { done(.allow); return }                       // goes on to createWebViewWith
    if a.targetFrame?.isMainFrame == false && ["http", "https", "about", "data", "blob"].contains(s) { done(.allow); return }
    if own || s == "about" { done(.allow); return }
    done(.cancel); if a.targetFrame?.isMainFrame == true { UIApplication.shared.open(u) }
  }
  func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
    if let u = a.request.url, let s = u.scheme, ["http", "https"].contains(s) { UIApplication.shared.open(u) }
    return nil
  }

  // The page's own question is answered here; iOS still asks once for the microphone.
  func webView(_ w: WKWebView, requestMediaCapturePermissionFor o: WKSecurityOrigin, initiatedByFrame f: WKFrameInfo, type t: WKMediaCaptureType, decisionHandler done: @escaping (WKPermissionDecision) -> Void) {
    done(f.isMainFrame && o.host == start?.host && t == .microphone ? .grant : .prompt)
  }

  // confirm() and alert() do nothing in a bare web view.
  private func ask(_ m: String, _ acts: [UIAlertAction], _ lost: () -> Void) {
    let a = UIAlertController(title: nil, message: m, preferredStyle: .alert); acts.forEach(a.addAction)
    var top: UIViewController = self; while let p = top.presentedViewController { top = p }
    if top is UIAlertController || view.window == nil { lost(); return }
    top.present(a, animated: true)
  }
  func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping () -> Void) {
    ask(m, [UIAlertAction(title: "باشه", style: .default) { _ in done() }], done)
  }
  func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping (Bool) -> Void) {
    ask(m, [UIAlertAction(title: "نه", style: .cancel) { _ in done(false) }, UIAlertAction(title: "آره", style: .default) { _ in done(true) }], { done(false) })
  }
}
