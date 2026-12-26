import XCTest
final class AppTest: XCTestCase {
  let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard"), sf = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari"), app = XCUIApplication()
  let base = "http://localhost:8125"
  func http(_ path: String, _ body: Data? = nil) {
    var r = URLRequest(url: URL(string: base + path)!); r.timeoutInterval = 15
    if let b = body { r.httpMethod = "POST"; r.httpBody = b }
    let s = DispatchSemaphore(value: 0); URLSession.shared.dataTask(with: r) { _, _, _ in s.signal() }.resume(); _ = s.wait(timeout: .now() + 16)
  }
  func log(_ t: String) { http("/log", t.data(using: .utf8)) }
  func shot(_ n: String) { http("/save?n=\(n).jpg", XCUIScreen.main.screenshot().image.jpegData(compressionQuality: 0.6)) }
  func tree(_ n: String, _ a: XCUIApplication) { http("/save?n=\(n).txt", a.debugDescription.data(using: .utf8)) }
  func nap(_ t: Double) { Thread.sleep(forTimeInterval: t) }
  @discardableResult func tap(_ label: String, _ wait: Double = 5) -> Bool {
    let e = app.buttons[label].firstMatch
    if e.waitForExistence(timeout: wait) { if label == "فرمان صوتی" { mic = CGPoint(x: e.frame.midX, y: e.frame.midY) }; e.tap(); log("tapped \(label)"); return true }
    log("MISSING \(label)"); return false }
  var mic = CGPoint.zero
  func pt(_ p: CGPoint) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)) }
  func micTap() { if mic == .zero { tap("فرمان صوتی", 10) } else { pt(mic).tap(); log("mic tap") } }
  func hold(_ t: Double) { pt(mic).press(forDuration: t); log("held \(t)s") }
  func close() { pt(CGPoint(x: 200, y: 190)).tap(); nap(1.2) }
  func allow(_ n: String) -> Bool {
    for a in [sb, app] { for l in ["Allow", "OK"] { let b = a.alerts.buttons[l].firstMatch
        if b.waitForExistence(timeout: 1.5) { shot(n); log("permission window in \(a == sb ? "system" : "app"): \(a.alerts.firstMatch.label)"); b.tap(); nap(1); return true } } }
    log("no permission window"); return false }
  func testApp() {
    continueAfterFailure = true
    addUIInterruptionMonitor(withDescription: "any") { _ in true }
    app.launch(); nap(11); shot("a01_start"); tree("a01_start", app)
    log("--- confirm, alert"); tap("T1"); nap(1.5); shot("a02_confirm"); tap("آره", 3); nap(1); tap("T2"); nap(1.5); shot("a03_alert"); tap("باشه", 3); nap(1)
    log("--- first use of the mic"); micTap(); nap(2); shot("a04_prompt"); if allow("a04_prompt") { log(allow("a04_second") ? "SECOND WINDOW" : "one window only") }
    nap(5); shot("a05_rec"); micTap(); nap(9); shot("a06_sheet"); close()
    log("--- hold"); hold(6); nap(8); shot("a07_hold"); close()
    log("--- ready-made voice, tap"); micTap(); nap(7); micTap(); nap(9); shot("a08_sheet"); tap("✅ اعمال کن", 6); nap(3); shot("a09_applied"); tap("T4"); nap(1)
    log("--- ready-made voice, hold"); hold(8); nap(9); shot("a10_hold"); close()
    log("--- relaunch"); app.terminate(); nap(2); app.launch(); nap(10); shot("a11_again"); micTap(); nap(2); log("asks again: \(allow("a12_prompt"))"); nap(2); micTap(); nap(8); close()
    log("--- outside link"); tap("T3"); nap(5); shot("a13_outside"); log("app \(app.state.rawValue) safari \(sf.state.rawValue)"); app.activate(); nap(2); shot("a14_back")
    log("--- offline"); http("/down?s=25"); app.terminate(); nap(1); app.launch(); nap(12); shot("a15_offline"); nap(16); log("done")
  }
}
