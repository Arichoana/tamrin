import XCTest
final class PWA: XCTestCase {
  let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
  let sf = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
  let wa = XCUIApplication(bundleIdentifier: "com.apple.webapp")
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
  @discardableResult func tap(_ apps: [XCUIApplication], _ labels: [String], _ wait: Double = 4) -> Bool {
    let p = NSPredicate(format: "label IN %@ OR identifier IN %@", labels, labels), end = Date().addingTimeInterval(wait)
    repeat { for a in apps where a.state != .notRunning {
        for q in [a.buttons.matching(p), a.cells.matching(p), a.descendants(matching: .any).matching(p)] {
          let e = q.firstMatch
          if e.exists && e.isHittable { let l = e.label, f = e.frame; last = CGPoint(x: f.midX, y: f.midY); e.tap(); log("tapped \(l) at \(Int(f.midX)),\(Int(f.midY))"); return true } } }
      nap(0.4) } while Date() < end
    log("MISSING \(labels)"); return false
  }
  var last = CGPoint.zero, micAt = CGPoint.zero
  var front: XCUIApplication?
  func at(_ p: CGPoint) { (front ?? sb).coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)).tap() }
  func mic(_ app: XCUIApplication, _ n: String) {
    front = app
    if micAt == .zero { if tap([app], ["فرمان صوتی"], 8) { micAt = last } } else { at(micAt); log("mic tap") }
    nap(1.5); shot(n) }
  func allow(_ app: XCUIApplication) {
    for a in [app, sb] { let b = a.alerts.buttons["Allow"].firstMatch; if b.waitForExistence(timeout: 2) { b.tap(); log("ALLOWED in \(a == sb ? "springboard" : "app")"); nap(1); let c = sb.alerts.buttons["Allow"].firstMatch; if c.exists { c.tap(); log("system Allow too") }; return } }
    log("no permission window")
  }
  func testHome() {
    addUIInterruptionMonitor(withDescription: "mic") { _ in true }
    continueAfterFailure = true
    sf.launch(); nap(3); sf.open(URL(string: base + "/index.html")!); nap(7); shot("h01_safari"); tree("h01_safari", sf)
    tap([sf], ["Close", "Dismiss", "close"], 3); nap(1)
    if !tap([sf], ["Share", "ShareButton"], 1) {
      tap([sf], ["More", "MoreMenuButton", "MoreButton", "More Menu", "Page Menu", "PageFormatMenuButton"], 4); nap(1.5); shot("h02_more"); tree("h02_more", sf); tap([sf, sb], ["Share", "ShareButton"], 4) }
    nap(6); shot("h03_share"); tree("h03_share", sf); tree("h03_share_sb", sb)
    if !tap([sf, sb], ["Add to Home Screen"], 2) {
      tap([sf, sb], ["View More", "Show More", "View More Actions"], 2); nap(2); shot("h03b_more"); tree("h03b_more", sf)
      for _ in 0..<4 { if tap([sf, sb], ["Add to Home Screen"], 1) { break }
        let a = sf.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)), b = sf.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)); a.press(forDuration: 0.05, thenDragTo: b); nap(1.5) }
      shot("h03c_scrolled") }
    nap(3); shot("h04_add"); tree("h04_add", sf)
    tap([sf, sb], ["Add"], 4); nap(4); shot("h05_added")
    XCUIDevice.shared.press(.home); nap(2); shot("h06_home"); tree("h06_home", sb)
    let ic = sb.icons.allElementsBoundByIndex.map { $0.label }; log("icons \(ic)")
    let mine = ic.filter { $0.contains("تمرین") || $0.lowercased().contains("tamrin") || $0.contains("Basic") }
    var app = wa
    if let name = mine.last {
      if !sb.icons[name].firstMatch.isHittable { sb.swipeLeft(); nap(1) }
      sb.icons[name].firstMatch.tap(); nap(7); shot("h07_app"); log("webapp state \(wa.state.rawValue)")
    } else { log("NO ICON, using Safari"); app = sf; sf.activate(); nap(4); shot("h07_app") }
    tree("h07_app", app)
    mic(app, "h08_prompt"); tree("h08_prompt_sb", sb)
    allow(app); nap(1); shot("h09_rec")
    http("/play?f=a5"); nap(7); shot("h10_rec2"); mic(app, "h11_after"); nap(9); shot("h12_sheet"); tree("h12_sheet", app)
    tap([app], ["✅ اعمال کن"], 3); nap(2.5); shot("h13_applied")
    mic(app, "h14_second"); allow(app); http("/play?f=a1"); nap(4.5); mic(app, "h15_after"); nap(8); shot("h16_sheet2"); tree("h16_sheet2", app)
    if let name = mine.last { wa.terminate(); nap(2); sb.icons[name].firstMatch.tap(); nap(6); mic(app, "h17_relaunch"); tree("h17_relaunch_sb", sb) }
  }
}
