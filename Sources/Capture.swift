import AVFoundation
import Cocoa

final class Capture {
  let engine = AVAudioEngine()
  let url: URL
  let lock = NSLock()
  var pcm = Data()
  var failed = false
  init(url: URL) { self.url = url }
  func record() -> Bool {
    let node = engine.inputNode
    let src = node.outputFormat(forBus: 0)
    guard src.channelCount > 0, src.sampleRate > 0,
      let dst = AVAudioFormat(
        commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true),
      let converter = AVAudioConverter(from: src, to: dst)
    else { return false }
    node.installTap(onBus: 0, bufferSize: 2048, format: src) { [weak self] b, _ in
      self?.consume(b, converter, dst)
    }
    do {
      try engine.start()
      return true
    } catch {
      node.removeTap(onBus: 0)
      return false
    }
  }
  func consume(_ b: AVAudioPCMBuffer, _ converter: AVAudioConverter, _ dst: AVAudioFormat) {
    let cap = AVAudioFrameCount(ceil(Double(b.frameLength) * 16000 / b.format.sampleRate)) + 128
    guard let out = AVAudioPCMBuffer(pcmFormat: dst, frameCapacity: cap) else { return }
    var err: NSError?
    var supplied = false
    let status = converter.convert(to: out, error: &err) { _, s in
      if supplied {
        s.pointee = .noDataNow
        return nil
      }
      supplied = true
      s.pointee = .haveData
      return b
    }
    lock.lock()
    defer { lock.unlock() }
    if status == .error {
      failed = true
      return
    }
    if let data = out.int16ChannelData, out.frameLength > 0 {
      pcm.append(
        UnsafeRawPointer(data[0]).assumingMemoryBound(to: UInt8.self),
        count: Int(out.frameLength) * 2)
    }
  }
  func snapshot(_ tail: Bool) -> Data {
    lock.lock()
    defer { lock.unlock() }
    if failed { return Data() }
    return tail ? Data(pcm.suffix(32000 * 12)) : pcm
  }
  static func save(_ samples: Data, _ path: URL) throws {
    var wav = Data()
    func ascii(_ v: String) { wav.append(contentsOf: v.utf8) }
    func le<T: FixedWidthInteger>(_ value: T) {
      var x = value.littleEndian
      withUnsafeBytes(of: &x) { wav.append(contentsOf: $0) }
    }
    ascii("RIFF")
    le(UInt32(36 + samples.count))
    ascii("WAVEfmt ")
    le(UInt32(16))
    le(UInt16(1))
    le(UInt16(1))
    le(UInt32(16000))
    le(UInt32(32000))
    le(UInt16(2))
    le(UInt16(16))
    ascii("data")
    le(UInt32(samples.count))
    wav.append(samples)
    try wav.write(to: path, options: .atomic)
  }
  func stop(_ write: Bool = false) {
    engine.stop()
    engine.inputNode.removeTap(onBus: 0)
    if write { try? Self.save(snapshot(false), url) }
  }
}

final class DragSurface: NSView {
  var offset = NSPoint.zero
  var moved: ((NSPoint) -> Void)?
  var done: (() -> Void)?
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? { bounds.contains(point) ? self : nil }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
  override func mouseDown(with e: NSEvent) { offset = e.locationInWindow }
  override func mouseDragged(with e: NSEvent) {
    guard let window = window else { return }
    let pt = window.convertPoint(toScreen: e.locationInWindow)
    moved?(NSPoint(x: pt.x - offset.x, y: pt.y - offset.y))
  }
  override func mouseUp(with e: NSEvent) { done?() }
}
final class Captions {
  var skin: Skin { Skin(rawValue: prefs.integer(forKey: "captionSkin")) ?? .graphite }
  var sending = false
  var size: CGFloat { CGFloat(min(32, max(16, prefs.object(forKey: "captionSize") as? Int ?? 22))) }
  var rows: Int { min(4, max(1, prefs.object(forKey: "captionRows") as? Int ?? 2)) }
  var opacity: Int { min(100, max(55, prefs.object(forKey: "captionOpacity") as? Int ?? 94)) }
  var hints: Bool { prefs.object(forKey: "captionHint") as? Bool ?? true }
  var lineHeight: CGFloat { ceil(size * 1.36) }
  var height: CGFloat { 52 + lineHeight * CGFloat(rows) }
  var headerSize: CGFloat { min(18, max(14, round(size * 0.63))) }
  func refresh() {
    guard panel.isVisible else { return }
    let previous = line.stringValue
    show(adjust: adjusting)
    if !adjusting { display(previous) }
  }
  let hint = NSTextField(labelWithString: "")
  let prefs: UserDefaults
  var adjusting = false
  let positionKey = "voiceCaptionPositionV1"
  func number(_ screen: NSScreen) -> Int {
    (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.intValue
      ?? -1
  }
  func clamped(_ p: NSPoint, _ f: NSRect, _ width: CGFloat) -> NSPoint {
    NSPoint(x: min(max(f.minX, p.x), f.maxX - width), y: min(max(f.minY, p.y), f.maxY - height))
  }
  func move(_ p: NSPoint) {
    let w = panel.frame.width
    let center = NSPoint(x: p.x + w / 2, y: p.y + height / 2)
    guard
      let screen = NSScreen.screens.first(where: { $0.frame.contains(center) }) ?? panel.screen
        ?? NSScreen.main
    else { return }
    let f = screen.visibleFrame
    let pos = clamped(p, f, w)
    panel.setFrameOrigin(pos)
    prefs.set(
      [
        "screen": Double(number(screen)), "x": Double((pos.x - f.minX) / max(1, f.width - w)),
        "y": Double((pos.y - f.minY) / max(1, f.height - height)),
      ], forKey: positionKey)
  }
  func reset() {
    prefs.removeObject(forKey: positionKey)
    if panel.isVisible { show(adjust: adjusting) }
  }
  let panel = NSPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  let line = NSTextField(wrappingLabelWithString: "")
  let badge = NSTextField(labelWithString: tr("●  实时预览", "●  Live draft", "●  プレビュー"))
  init(_ defaults: UserDefaults = .standard) {
    prefs = defaults
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.level = .floating
    panel.hidesOnDeactivate = false
    panel.ignoresMouseEvents = false
    panel.isMovable = false
    panel.becomesKeyOnlyIfNeeded = true
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    let box = DragSurface()
    box.moved = { [weak self] pos in self?.move(pos) }
    box.done = { [weak self] in if self?.adjusting == true { self?.hide() } }
    box.wantsLayer = true
    box.layer?.cornerRadius = 16
    box.layer?.backgroundColor = NSColor(white: 0.08, alpha: 0.94).cgColor
    panel.contentView = box
    badge.textColor = NSColor.systemMint
    badge.font = .systemFont(ofSize: 12, weight: .semibold)

    hint.font = .systemFont(ofSize: 12)
    hint.textColor = NSColor(white: 0.8, alpha: 1)
    line.font = .systemFont(ofSize: 18, weight: .medium)
    line.textColor = .white
    line.maximumNumberOfLines = 2
    line.lineBreakMode = .byWordWrapping
    for v in [line, badge, hint] { box.addSubview(v) }
    hint.identifier = NSUserInterfaceItemIdentifier("hint")
  }
  func show(adjust: Bool = false) {
    adjusting = adjust
    let saved = prefs.dictionary(forKey: positionKey) as? [String: Double]
    let screen = NSScreen.screens.first(where: { Double(number($0)) == saved?["screen"] })
    let f = (screen ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
    badge.stringValue =
      adjust
      ? tr("调整字幕位置", "Move captions", "字幕の位置調整")
      : (sending ? tr("⌘   直发", "⌘   Send", "⌘   送信") : tr("⌥   输入", "⌥   Dictate", "⌥   入力"))
    hint.stringValue =
      adjust
      ? tr("松开鼠标保存", "Release to save", "離して保存")
      : (sending
        ? tr("松手发送 · Esc 取消", "Release to send · Esc to cancel", "離して送信 · Esc で取消")
        : tr("松手输入 · Esc 取消", "Release to type · Esc to cancel", "離して入力 · Esc で取消"))
    badge.font = .systemFont(ofSize: headerSize, weight: .semibold)
    hint.font = .systemFont(ofSize: headerSize)
    hint.isHidden = !adjust && !hints
    line.font = .systemFont(ofSize: size, weight: .medium)
    line.maximumNumberOfLines = rows
    skin.apply(panel.contentView!, badge, hint, line, opacity)
    let w = min(630, f.width - 36)
    panel.setFrame(
      NSRect(x: f.midX - w / 2, y: f.minY + 38, width: w, height: height), display: false)
    if screen != nil, let x = saved?["x"], let y = saved?["y"] {
      panel.setFrameOrigin(
        clamped(
          NSPoint(
            x: f.minX + CGFloat(x) * (f.width - w), y: f.minY + CGFloat(y) * (f.height - height)),
          f, w))
    }
    badge.frame = NSRect(x: 18, y: height - 35, width: 180, height: 24)
    hint.alignment = .right
    hint.frame = NSRect(x: w - 349, y: height - 35, width: 330, height: 24)
    line.frame = NSRect(x: 17, y: 11, width: w - 34, height: height - 50)
    line.stringValue =
      adjust ? tr("拖到合适的位置", "Drag to reposition", "ドラッグして移動") : tr("正在听…", "Listening…", "聞き取り中…")
    panel.orderFrontRegardless()
  }
  func display(_ s: String) {
    var text = String(s.suffix(100))
    while text.count > 2
      && (text as NSString).boundingRect(
        with: NSSize(width: line.frame.width - size - 6, height: 1000),
        options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: line.font!]
      ).height > line.frame.height - 2
    { text.removeFirst() }
    line.stringValue = (text.count < s.count ? "…" : "") + text
  }
  func hide() {
    adjusting = false
    panel.orderOut(nil)
    line.stringValue = ""
  }
}
