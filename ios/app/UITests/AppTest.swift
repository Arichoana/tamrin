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
  // ---- TV
  func ch(_ a: XCUIApplication, _ n: String) { let b = a.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", n)).firstMatch
    if b.waitForExistence(timeout: 8) { b.tap(); log("channel \(n)") } else { log("MISSING channel \(n)") } }
  func btn(_ a: XCUIApplication, _ l: String) { let b = a.buttons.matching(NSPredicate(format: "label == %@", l)).firstMatch
    if b.waitForExistence(timeout: 3) { log("press \(l) \(b.frame)"); b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() } else { log("MISSING \(l)") } }
  func at(_ a: XCUIApplication, _ x: Double, _ y: Double) -> XCUICoordinate { a.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
  func drag(_ a: XCUIApplication, _ x: Double, _ y: Double, _ x2: Double, _ y2: Double, _ n: String) { at(a, x, y).press(forDuration: 0.03, thenDragTo: at(a, x2, y2), withVelocity: .fast, thenHoldForDuration: 0); log("drag \(n)") }
  func openTV(_ a: XCUIApplication) { for i in 1...6 { btn(a, "T5"); if a.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "کافه فیلم")).firstMatch.waitForExistence(timeout: 5) { log("tv tab open, try \(i)"); nap(1); return } } }
  func tv(_ a: XCUIApplication, _ p: String) {
    openTV(a); ch(a, "کافه فیلم"); nap(9); shot(p + "1_cafe")
    drag(a, 0.5, 0.65, 0.5, 0.40, "to the next channel"); nap(8); shot(p + "2_next")
    drag(a, 0.5, 0.40, 0.5, 0.65, "back"); nap(7)
    at(a, 0.5, 0.5).tap(); log("tap on the picture"); nap(1); shot(p + "3_bar"); btn(a, "قطعِ صدا"); nap(3)
    btn(a, "کانالِ بعدی"); nap(7); shot(p + "4_still_muted")
    at(a, 0.5, 0.5).tap(); nap(1); btn(a, "وصلِ صدا"); nap(3); btn(a, "مکث"); nap(3); btn(a, "پخش"); nap(3)
    XCUIDevice.shared.orientation = .landscapeLeft; nap(4); shot(p + "5_turned"); XCUIDevice.shared.orientation = .portrait; nap(4); shot(p + "6_back")
    btn(a, "بستن"); nap(2); shot(p + "7_small"); btn(a, "قطعِ صدا"); nap(3); btn(a, "وصلِ صدا"); nap(3)
    openTV(a); ch(a, "ایران اینترنشنال"); nap(8); shot(p + "7b_iran"); for i in 1...3 { drag(a, 0.5, 0.40, 0.5, 0.65, "previous \(i)"); nap(6) }; shot(p + "7c_prev"); btn(a, "بستن"); nap(1); openTV(a)
    ch(a, "رادیو فردا"); nap(8); shot(p + "8_radio"); drag(a, 0.5, 0.65, 0.5, 0.40, "radio to youtube"); nap(14); shot(p + "9_youtube")
    if a.buttons["قطعِ صدا"].firstMatch.exists == false { at(a, 0.5, 0.5).tap(); log("tap on youtube"); nap(6); shot(p + "10_youtube_tap") }
    btn(a, "قطعِ صدا"); nap(3); btn(a, "وصلِ صدا"); nap(3); drag(a, 0.5, 0.65, 0.5, 0.40, "youtube to youtube"); nap(12); shot(p + "11_youtube2")
    btn(a, "کانالِ بعدی"); nap(8); shot(p + "12_after"); btn(a, "بستن"); nap(2); btn(a, "✕ قطع پخش"); nap(3); shot(p + "13_stopped")
  }
  func testA_TV() {
    continueAfterFailure = true
    log("=== TV in the app"); app.launch(); nap(10); tv(app, "t"); app.terminate()
    log("=== TV in Safari"); XCUIDevice.shared.system.open(URL(string: base + "/index.html")!); nap(14); shot("s0_safari"); tv(sf, "s"); sf.terminate(); log("=== TV done")
  }
  // turn the phone, turn it back, close: three times each in Safari and in the app
  func closeAfterTurn(_ a: XCUIApplication, _ p: String) {
    openTV(a)
    for i in 1...3 { ch(a, "کافه فیلم"); nap(7)
      if i > 1 { XCUIDevice.shared.orientation = .landscapeLeft; nap(4); XCUIDevice.shared.orientation = .portrait; nap(5) }
      shot(p + "\(i)a"); btn(a, "بستن"); nap(6); shot(p + "\(i)b"); log("closed \(i)") }
  }
  func testB_Close() {
    continueAfterFailure = true
    log("=== close in Safari"); XCUIDevice.shared.system.open(URL(string: base + "/index.html")!); nap(14); closeAfterTurn(sf, "cs"); sf.terminate()
    log("=== close in the app"); app.launch(); nap(12); closeAfterTurn(app, "ca"); log("=== close done")
  }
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
