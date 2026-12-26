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
        for e in a.descendants(matching: .any).matching(p).allElementsBoundByIndex.reversed() where e.exists && e.isHittable { let l = e.label; e.tap(); log("tapped \(l) type \(e.elementType.rawValue)"); return true } }
      nap(0.4) } while Date() < end
    log("MISSING \(labels)"); return false
  }
  func mic(_ n: String) { tap([wa, sb], ["فرمان صوتی"], 6); nap(1.5); shot(n) }
  func testHome() {
    continueAfterFailure = true
    sf.launch(); nap(3); sf.open(URL(string: base + "/index.html")!); nap(7); shot("h01_safari"); tree("h01_safari", sf)
    tap([sf], ["Close", "Dismiss", "close"], 3); nap(1)
    if !tap([sf], ["Share", "ShareButton"], 1) {
      tap([sf], ["More", "MoreMenuButton", "MoreButton", "More Menu", "Page Menu", "PageFormatMenuButton"], 4); nap(1.5); shot("h02_more"); tree("h02_more", sf); tap([sf, sb], ["Share", "ShareButton"], 4) }
    nap(2.5); shot("h03_share"); tree("h03_share", sf)
    if !tap([sf, sb], ["Add to Home Screen"], 2) { for i in 0..<4 {
        if i == 0 { tap([sf, sb], ["View More", "More", "Show More"], 1); nap(1) } else { sf.swipeUp(); nap(1) }
        if tap([sf, sb], ["Add to Home Screen"], 1) { break } } }
    nap(3); shot("h04_add"); tree("h04_add", sf)
    tap([sf, sb], ["Add"], 4); nap(4); shot("h05_added")
    XCUIDevice.shared.press(.home); nap(2); shot("h06_home"); tree("h06_home", sb)
    let ic = sb.icons.allElementsBoundByIndex.map { $0.label }; log("icons \(ic)")
    let mine = ic.filter { $0.contains("تمرین") || $0.lowercased().contains("tamrin") || $0.contains("Basic") }
    guard let name = mine.last else { log("NO ICON"); return }
    if !sb.icons[name].firstMatch.isHittable { sb.swipeLeft(); nap(1) }
    sb.icons[name].firstMatch.tap(); nap(7); shot("h07_app"); log("webapp state \(wa.state.rawValue)"); tree("h07_app", wa)
    mic("h08_prompt"); tree("h08_prompt_sb", sb); tree("h08_prompt_wa", wa)
    tap([sb, wa], ["Allow", "OK"], 4); nap(1.2); shot("h09_rec")
    http("/play?f=a5"); nap(7.5); shot("h10_rec2"); mic("h11_after"); nap(9); shot("h12_sheet"); tree("h12_sheet", wa)
    tap([wa], ["✅ اعمال کن"], 3); nap(2.5); shot("h13_applied")
    mic("h14_second"); http("/play?f=a1"); nap(4.5); mic("h15_after"); nap(8); shot("h16_sheet2"); tree("h16_sheet2", wa)
    wa.terminate(); nap(2); sb.icons[name].firstMatch.tap(); nap(6); mic("h17_relaunch"); tree("h17_relaunch_sb", sb)
  }
}
