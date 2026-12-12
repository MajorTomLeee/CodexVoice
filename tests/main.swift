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
for skin in Skin.allCases {
  ui.skins.selectedSegment = skin.rawValue
  ui.change()
  precondition(Captions(defaults).skin == skin)
  for send in [false, true] {
    c.sending = send
    c.show()
    precondition(c.badge.stringValue.contains(send ? "⌘" : "⌥"))
    precondition(c.line.textColor == ui.text.textColor && c.badge.textColor == ui.badge.textColor)
    precondition(c.panel.contentView?.layer?.cornerRadius == skin.palette.radius)
    c.hide()
  }
}
ui.reset()
precondition(c.skin == .graphite)
for key in [VoiceKey.dictate, .direct] {
  let flags: UInt64 = key == .direct ? 0x100010 : 0x80040
  precondition(VoiceKey.pressed(flags) == key && !key.conflict(flags))
  for extra: UInt64 in [0x01, 0x04, 0x08, 0x20, 0x2000, 0x800000] {
    precondition(key.conflict(flags | extra))
  }
  for ghost in [false, true] {
    for opt in [false, true] {
      precondition(
        key.maySubmit(ghost: ghost, clientEnabled: opt) == (key == .direct && (ghost || opt)))
    }
  }
}
precondition(VoiceKey.pressed(0x50) == nil && VoiceKey.pressed(0x08) == nil)
print("4 styles × 2 modes and modifier checks passed")
precondition(stablePaneTitle("⠋ Example") == stablePaneTitle("⠼ Example"))
precondition(stablePaneTitle("Other") != stablePaneTitle("⠼ Example"))
precondition(stablePaneTitle("[ ! ] Action Required | Example") != "Example")
