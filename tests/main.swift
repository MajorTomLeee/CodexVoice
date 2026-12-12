import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let name = "test." + UUID().uuidString
let defaults = UserDefaults(suiteName: name)!
defer { defaults.removePersistentDomain(forName: name) }
let c = Captions(defaults)
let ui = CaptionOptions(c)
c.show()
precondition(c.size == 22 && !c.badge.stringValue.contains("可拖动"))
c.move(NSPoint(x: 190, y: 150))
let saved = defaults.dictionary(forKey: c.positionKey)! as NSDictionary
for n in [16, 22, 32] {
  for k in 1...4 {
    ui.size.integerValue = n
    ui.rows.selectedSegment = k - 1
    ui.hints.state = .off
    ui.opacity.integerValue = 75
    ui.change()
    c.display(String(repeating: "中文和英文 mixed case 继续测试。", count: 7) + "结尾")
    precondition(
      c.line.stringValue.hasSuffix("结尾") && c.hint.isHidden && c.line.maximumNumberOfLines == k
        && c.line.font!.pointSize == CGFloat(n))
    precondition(c.panel.screen!.visibleFrame.contains(c.panel.frame))
    precondition(Captions(defaults).size == CGFloat(n))
  }
}
ui.reset()
precondition(
  c.size == 22 && c.rows == 2 && c.hints && c.opacity == 94
    && saved.isEqual(defaults.dictionary(forKey: c.positionKey)!))
c.hide()
print("12 caption size and row checks passed")
for prefix in ["[ ! ]", "[ . ]"] {
  precondition(baseTitle(prefix + " Action Required | Example | demo") == "Example | demo")
}
precondition(baseTitle("Example | demo") == "Example | demo")
