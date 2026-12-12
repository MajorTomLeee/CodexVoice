import Cocoa

final class CaptionOptions: NSObject {
  let c: Captions
  let win = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 490, height: 590),
    styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
  let placement = NSSegmentedControl(
    labels: [tr("跟随输入框", "Follow input", "入力欄に追従"), tr("固定位置", "Fixed position", "位置を固定")],
    trackingMode: .selectOne, target: nil, action: nil)
  let skins = NSSegmentedControl(
    labels: Skin.allCases.map { $0.name }, trackingMode: .selectOne, target: nil, action: nil)
  let size = NSSlider(value: 22, minValue: 16, maxValue: 32, target: nil, action: nil)
  let opacity = NSSlider(value: 94, minValue: 55, maxValue: 100, target: nil, action: nil)
  let rows = NSSegmentedControl(
    labels: [
      tr("1 行", "1 line", "1 行"), tr("2 行", "2 lines", "2 行"), tr("3 行", "3 lines", "3 行"),
      tr("4 行", "4 lines", "4 行"),
    ], trackingMode: .selectOne, target: nil, action: nil)
  let hints = NSButton(
    checkboxWithTitle: tr("显示松手操作和取消提示", "Show send and cancel hints", "送信と取消のヒントを表示"), target: nil,
    action: nil)
  let sizeText = NSTextField(labelWithString: "")
  let opacityText = NSTextField(labelWithString: "")
  let sample = NSView()
  let badge = NSTextField(labelWithString: tr("●  实时预览", "●  Live draft", "●  プレビュー"))
  let help = NSTextField(
    labelWithString: tr("松手发送    ·    Esc 取消", "Release to send · Esc to cancel", "離して送信 · Esc で取消")
  )
  let text = NSTextField(wrappingLabelWithString: tr("这里显示实时字幕。", "Live captions", "ここに字幕を表示"))
  init(_ captions: Captions) {
    c = captions
    super.init()
    win.title = tr("字幕设置", "Captions", "字幕設定")
    win.isReleasedWhenClosed = false
    win.center()
    let view = win.contentView!
    func add(_ v: NSView, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
      v.frame = NSRect(x: x, y: y, width: w, height: h)
      view.addSubview(v)
    }
    func label(_ t: String, _ y: CGFloat) { add(NSTextField(labelWithString: t), 26, y, 96, 22) }
    let header = NSTextField(
      labelWithString: tr(
        "右 ⌥ 输入    ·    右 ⌘ 直发", "Right ⌥ Type  ·  Right ⌘ Send", "右 ⌥ 入力    ·    右 ⌘ 送信"))
    header.font = .systemFont(ofSize: 17, weight: .semibold)
    add(header, 26, 544, 291, 26)
    let meta = NSTextField(labelWithString: tr("更改自动保存", "Saved automatically", "自動保存"))
    meta.textColor = .secondaryLabelColor
    meta.alignment = .right
    add(meta, 314, 544, 150, 22)
    sample.wantsLayer = true
    sample.layer?.cornerRadius = 15
    add(sample, 26, 398, 438, 136)
    badge.textColor = .systemMint
    help.textColor = NSColor(white: 0.8, alpha: 1)
    help.alignment = .right
    text.textColor = .white
    text.lineBreakMode = .byWordWrapping
    for v in [badge, help, text] { sample.addSubview(v) }
    badge.frame = NSRect(x: 16, y: 97, width: 148, height: 25)
    help.frame = NSRect(x: 141, y: 97, width: 280, height: 25)
    label(tr("皮肤", "Theme", "テーマ"), 344)
    add(skins, 131, 342, 333, 30)
    label(tr("字幕字号", "Font size", "文字サイズ"), 291)
    add(size, 132, 291, 253, 24)
    add(sizeText, 390, 291, 75, 23)
    label(tr("最多显示", "Max lines", "最大行数"), 249)
    add(rows, 131, 247, 333, 28)
    label(tr("背景不透明度", "Opacity", "背景の不透明度"), 205)
    add(opacity, 132, 205, 253, 24)
    add(opacityText, 390, 205, 75, 23)
    for t in [sizeText, opacityText] {
      t.alignment = .right
      t.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
    }
    add(hints, 132, 167, 333, 24)
    for v: NSControl in [size, opacity, rows, hints, skins] {
      v.target = self
      v.action = #selector(change)
    }
    label(tr("显示方式", "Display", "表示方法"), 124)
    add(placement, 131, 122, 333, 28)
    placement.target = self
    placement.action = #selector(changePlacement)
    label(tr("小窗位置", "Position", "表示位置"), 82)
    func button(_ title: String, _ act: Selector, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat)
      -> NSButton
    {
      let b = NSButton(title: title, target: self, action: act)
      b.bezelStyle = .rounded
      add(b, x, y, w, 32)
      return b
    }
    _ = button(tr("调整位置…", "Move…", "位置調整…"), #selector(position), 125, 78, 126)
    _ = button(tr("底部居中", "Bottom center", "下中央"), #selector(center), 252, 78, 120)
    let sep = NSBox()
    sep.boxType = .separator
    add(sep, 26, 61, 438, 1)
    _ = button(tr("恢复默认外观", "Reset style", "外観をリセット"), #selector(reset), 18, 15, 132)
    button(tr("完成", "Done", "完了"), #selector(close), 378, 15, 94).keyEquivalent = "\r"
    load()
  }
  func open() {
    load()
    NSApp.activate(ignoringOtherApps: true)
    win.makeKeyAndOrderFront(nil)
  }
  @objc func changePlacement() {
    c.setFixed(placement.selectedSegment == 1, fallback: win.screen)
  }
  func load() {
    placement.selectedSegment = c.fixed ? 1 : 0
    skins.selectedSegment = c.skin.rawValue
    size.doubleValue = Double(c.size)
    opacity.integerValue = c.opacity
    rows.selectedSegment = c.rows - 1
    hints.state = c.hints ? .on : .off
    draw()
  }
  func draw() {
    sizeText.stringValue = "\(Int(c.size)) pt"
    opacityText.stringValue = "\(c.opacity)%"
    c.skin.apply(sample, badge, help, text, c.opacity)
    badge.stringValue = tr("⌥   输入", "⌥   Dictate", "⌥   入力")
    help.stringValue = tr("松手输入 · Esc 取消", "Release to type · Esc to cancel", "離して入力 · Esc で取消")
    badge.font = .systemFont(ofSize: c.headerSize, weight: .semibold)
    help.font = .systemFont(ofSize: min(15, c.headerSize))
    help.isHidden = !c.hints
    text.font = .systemFont(ofSize: c.size, weight: .medium)
    text.maximumNumberOfLines = min(c.rows, 2)
    text.frame = NSRect(x: 16, y: 8, width: 406, height: 88)
    text.stringValue =
      c.rows == 1
      ? tr("这里显示实时字幕。", "Live captions", "ここに字幕を表示")
      : tr(
        "这里显示实时字幕。\n两种模式共用这个小窗。", "Live captions\nOne panel for both keys.", "ここに字幕を表示\n両モードで共通です。")
  }
  @objc func change() {
    c.prefs.set(skins.selectedSegment, forKey: "captionSkin")
    c.prefs.set(Int(size.doubleValue.rounded()), forKey: "captionSize")
    c.prefs.set(Int(opacity.doubleValue.rounded()), forKey: "captionOpacity")
    c.prefs.set(rows.selectedSegment + 1, forKey: "captionRows")
    c.prefs.set(hints.state == .on, forKey: "captionHint")
    draw()
    c.refresh()
  }
  @objc func position() {
    win.orderOut(nil)
    c.show(adjust: true)
  }
  @objc func center() {
    c.reset()
    c.show(adjust: true)
  }
  @objc func close() {
    if c.adjusting { c.hide() }
    win.close()
  }
  @objc func reset() {
    for k in ["captionSkin", "captionSize", "captionOpacity", "captionRows", "captionHint"] {
      c.prefs.removeObject(forKey: k)
    }
    load()
    c.refresh()
  }
}
