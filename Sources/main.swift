import AVFoundation
import Carbon
import Cocoa

let ghost = "com.mitchellh.ghostty"
let app = NSApplication.shared
let fm = FileManager.default
let work = fm.homeDirectoryForCurrentUser.appendingPathComponent(
  "Library/Application Support/CodexVoice")
func script(_ s: String) -> NSAppleEventDescriptor? {
  var err: NSDictionary?
  let r = NSAppleScript(source: "tell application id \"\(ghost)\"\n" + s + "\nend tell")?
    .executeAndReturnError(&err)
  return err == nil ? r : nil
}
func literal(_ s: String) -> String {
  "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    + "\""
}
func foreground() -> Bool { NSWorkspace.shared.frontmostApplication?.bundleIdentifier == ghost }
func current() -> (String, String)? {
  guard foreground(),
    let d = script(
      "if not frontmost then return false\nset t to focused terminal of selected tab of front window\nreturn {id of t, name of t}"
    ), d.numberOfItems == 2, let id = d.atIndex(1)?.stringValue, UUID(uuidString: id) != nil,
    let name = d.atIndex(2)?.stringValue
  else { return nil }
  return (id, name)
}
func title(_ id: String) -> String? {
  guard !NSRunningApplication.runningApplications(withBundleIdentifier: ghost).isEmpty else {
    return nil
  }
  return script("return name of (terminal id \(literal(id)))")?.stringValue
}
func worker(_ args: [String], _ input: String = "") -> String {
  let p = Process()
  let out = Pipe()
  let stdin = Pipe()
  p.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
  p.arguments = ["-B", Bundle.main.path(forResource: "worker", ofType: "py")!] + args
  p.standardOutput = out
  p.standardInput = stdin
  p.standardError = FileHandle.nullDevice
  do { try p.run() } catch { return "" }
  stdin.fileHandleForWriting.write(Data(input.utf8))
  stdin.fileHandleForWriting.closeFile()
  let data = out.fileHandleForReading.readDataToEndOfFile()
  p.waitUntilExit()
  return p.terminationStatus == 0
    ? (String(data: data, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    : ""
}
func session(_ name: String) -> String { worker(["session"], baseTitle(name)) }

private final class SessionSnapshot: @unchecked Sendable {
  private let ready = DispatchGroup()
  private var result = ""
  init(name: String?) {
    guard let name = name else { return }
    ready.enter()
    DispatchQueue.global(qos: .userInitiated).async {
      self.result = session(name)
      self.ready.leave()
    }
  }
  func value() -> String {
    ready.wait()
    return result
  }
}

// A question can share its title with a permission prompt. Never press
// Return in this state, and never type into a background prompt.
func fillQuestion(_ text: String, id: String, name: String) -> Bool {
  guard current()?.0 == id, !name.contains("\n"), !name.contains("\r") else { return false }
  let src = """
    if not frontmost then return false
    set t to focused terminal of selected tab of front window
    if id of t is not \(literal(id)) then return false
    set currentTitle to name of t
    if currentTitle is not \(literal("[ ! ] Action Required | " + baseTitle(name))) and currentTitle is not \(literal("[ . ] Action Required | " + baseTitle(name))) then return false
    input text \(literal(text)) to t
    return true
    """
  return script(src)?.booleanValue == true
}
func send(_ text: String, id: String, name: String) -> Bool {
  let stable = stablePaneTitle(name)
  guard !stable.isEmpty && !stable.contains("\n") && !stable.contains("\r") else { return false }
  let src = """
    set t to terminal id \(literal(id))
    set expected to \(literal(stable))
    set currentTitle to name of t
    if currentTitle is not expected then
      if (length of currentTitle) is not ((length of expected) + 2) then return false
      if (text 2 thru -1 of currentTitle) is not (" " & expected) then return false
      if (id of character 1 of currentTitle) < 10240 or (id of character 1 of currentTitle) > 10495 then return false
    end if
    input text \(literal(text)) to t
    delay 0.20
    set currentTitle to name of t
    if currentTitle is not expected then
      if (length of currentTitle) is not ((length of expected) + 2) then return false
      if (text 2 thru -1 of currentTitle) is not (" " & expected) then return false
      if (id of character 1 of currentTitle) < 10240 or (id of character 1 of currentTitle) > 10495 then return false
    end if
    send key "enter" to t
    return true
    """
  return script(src)?.booleanValue == true
}
class Voice: NSObject {
  let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  var rec: Capture?
  let captions = Captions()
  let clientOptions = ClientOptions()
  let speechOptions = SpeechOptions()
  var previewBusy = false
  var initialDraft = ""
  var recordingPID: pid_t = -1
  var early: Capture?
  func endEarly() {
    early?.stop()
    early = nil
  }
  func preview(_ capture: Capture, _ token: Int) {
    guard seq == token, rec === capture else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) { [weak self, weak capture] in
      if let c = capture { self?.preview(c, token) }
    }
    captions.track(recordingPID)
    guard !previewBusy else { return }
    let data = capture.snapshot(true)
    guard data.count >= 12800 else { return }
    previewBusy = true
    DispatchQueue.global(qos: .userInitiated).async {
      let url = work.appendingPathComponent("clip-" + UUID().uuidString + ".wav")
      let text: String
      do {
        try Capture.save(data, url)
        text = previewEngine.request("preview", url.path)
      } catch { text = "" }
      try? fm.removeItem(at: url)
      DispatchQueue.main.async {
        self.previewBusy = false
        guard self.seq == token, self.rec === capture, !text.isEmpty else { return }
        if data.count < 32000 * 11 { self.initialDraft = String(text.prefix(96)) }
        self.captions.display(text)
      }
    }
  }
  var voiceKey = VoiceKey.dictate
  let finals = DispatchQueue(label: "voice.finals", qos: .userInitiated)
  var queued = Set<Int>()
  var busy = false, pending = ""
  var held = false, blocked = false
  var began = 0.0
  var keys: UInt32 = 0
  var cancelKey: EventHotKeyRef?
  var seq = 0
  var startStamp = [UInt32]()
  let status = NSMenuItem(
    title: tr(
      "右 ⌥ 输入 · 右 ⌘ 直发", "Right ⌥ Dictate · Right ⌘ Send",
      "右 ⌥ 入力 · 右 ⌘ 送信"),
    action: nil, keyEquivalent: "")
  override init() {
    super.init()
    if let files = try? fm.contentsOfDirectory(at: work, includingPropertiesForKeys: nil) {
      for f in files
      where f.lastPathComponent.hasPrefix("clip-") && f.pathExtension == "wav"
        && UUID(uuidString: String(f.deletingPathExtension().lastPathComponent.dropFirst(5))) != nil
      { try? fm.removeItem(at: f) }
    }
    permissions()
    let menu = NSMenu()
    menu.addItem(status)
    let settings = NSMenuItem(
      title: tr("字幕设置…", "Caption settings…", "字幕設定…"), action: #selector(openSettings),
      keyEquivalent: ",")
    settings.target = self
    menu.addItem(settings)
    speechOptions.attach(menu)
    clientOptions.attach(menu)
    menu.addItem(.separator())
    for (t, a) in [
      (tr("调整字幕位置…", "Move captions…", "字幕の位置調整…"), #selector(arrange)),
      (tr("恢复底部居中", "Reset position", "位置をリセット"), #selector(resetPosition)),
      (tr("检查权限", "Check permissions", "権限を確認"), #selector(check)),
      (tr("取消录音或发送", "Cancel recording or delivery", "録音・送信を取消"), #selector(cancel)),
      (tr("复制上次转录", "Copy last transcript", "前回の文字起こしをコピー"), #selector(copyText)),
      (tr("退出", "Quit", "終了"), #selector(quit)),
    ] {
      let x = NSMenuItem(title: t, action: a, keyEquivalent: "")
      x.target = self
      menu.addItem(x)
    }
    item.menu = menu
    var types = [
      EventTypeSpec(
        eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
      EventTypeSpec(
        eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
    ]
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, ev, _ in
        guard let ev = ev else { return noErr }
        var k = EventHotKeyID()
        GetEventParameter(
          ev, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
          MemoryLayout<EventHotKeyID>.size, nil, &k)
        if k.id == 2 && GetEventKind(ev) == UInt32(kEventHotKeyPressed) { voice.cancel() }
        return noErr
      }, 2, &types, nil, nil)
    set(
      "就绪",
      tr(
        "右 ⌥ 输入 · 右 ⌘ 直发", "Right ⌥ Dictate · Right ⌘ Send",
        "右 ⌥ 入力 · 右 ⌘ 送信"))
    let timer = Timer(timeInterval: 0.02, repeats: true) { [weak self] _ in self?.poll() }
    timer.tolerance = 0.004
    RunLoop.main.add(timer, forMode: .common)
  }
  func poll() {
    let source = CGEventSourceStateID.combinedSessionState
    let flags = CGEventSource.flagsState(source).rawValue
    let pressed = VoiceKey.pressed(flags)
    let down = flags & 0x50 != 0
    if !held && !down { return }
    let now = ProcessInfo.processInfo.systemUptime
    let count = CGEventSource.counterForEventType(source, eventType: .keyDown)
    if !held { voiceKey = pressed ?? .dictate }
    let chord = voiceKey.conflict(flags) || (down && pressed != voiceKey)
    if !held {
      held = true
      startStamp = FieldTarget.inputStamp()
      began = now
      keys = count
      recordingPID = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
      if queued.count >= 4 && !chord {
        feedback(tr("已有 4 条待处理，请稍后再录", "4 pending. Try again shortly.", "4 件処理中です。しばらくお待ちください"))
      }
      blocked =
        busy || queued.count >= 4 || recordingPID < 0 || chord
        || recordingPID == ProcessInfo.processInfo.processIdentifier
      if !blocked && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized {
        let r = Capture(url: work.appendingPathComponent("clip-" + UUID().uuidString + ".wav"))
        if r.record() {
          early = r
          captions.beginTracking(recordingPID)
        }
      }
      return
    }
    if !blocked
      && (chord || count != keys
        || NSWorkspace.shared.frontmostApplication?.processIdentifier != recordingPID)
    {
      blocked = true
      endEarly()
      if rec != nil { cancel() }
    }
    if !down {
      held = false
      endEarly()
      if !blocked && rec != nil {
        if now - began < 0.40 { cancel() } else { stop() }
      }
      return
    }
    if !blocked && rec == nil && now - began >= 0.14 {
      start()
      if rec == nil {
        endEarly()
        blocked = true
      }
    }
  }
  func set(_ label: String, _ info: String) {
    let symbol: String
    switch label {
    case "● 录音": symbol = "waveform.circle.fill"
    case "转写…": symbol = "ellipsis.circle"
    case "已提交": symbol = "paperplane.fill"
    case "待复制": symbol = "doc.on.clipboard"
    case "就绪", "已取消": symbol = "mic"
    default: symbol = "exclamationmark.triangle"
    }
    let icon =
      NSImage(systemSymbolName: symbol, accessibilityDescription: info)
      ?? NSImage(systemSymbolName: "mic", accessibilityDescription: info)
    icon?.isTemplate = true
    item.button?.title = ""
    item.button?.image = icon
    status.title = info
    item.button?.toolTip = info
    if label == "已提交" {
      let token = seq
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
        if token == self.seq && !self.busy {
          self.set(
            "就绪",
            tr(
              "右 ⌥ 输入 · 右 ⌘ 直发", "Right ⌥ Dictate · Right ⌘ Send",
              "右 ⌥ 入力 · 右 ⌘ 送信"))
        }
      }
    }
    try? info.write(to: work.appendingPathComponent("state"), atomically: true, encoding: .utf8)
  }
  lazy var options = CaptionOptions(captions)
  @objc func openSettings() { if rec == nil { options.open() } }
  @objc func arrange() {
    guard rec == nil else { return }
    if captions.adjusting { captions.hide() } else { captions.show(adjust: true) }
  }
  @objc func resetPosition() {
    if captions.adjusting { captions.hide() }
    captions.reset()
  }
  @objc func copyText() {
    if !pending.isEmpty {
      NSPasteboard.general.clearContents()
      NSPasteboard.general.setString(pending, forType: .string)
    }
  }
  @objc func quit() {
    cancel()
    app.terminate(nil)
  }
  func permissions() {
    let info = "AX=\(AXIsProcessTrusted()) post=\(CGPreflightPostEventAccess())"
    try? info.write(
      to: work.appendingPathComponent("input-status"), atomically: true, encoding: .utf8)
  }
  func feedback(_ message: String) {
    let token = seq
    captions.show()
    captions.badge.stringValue = "CodexVoice"
    captions.hint.isHidden = true
    captions.display(message)
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
      if token == self.seq && !self.captions.adjusting { self.captions.hide() }
    }
  }
  private var permissionTimer: Timer?
  @objc func check() {
    permissionTimer?.invalidate()
    permissions()
    if !AXIsProcessTrusted() {
      _ = AXIsProcessTrustedWithOptions(
        [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
      set(
        "权限", tr("请允许 CodexVoice 使用辅助功能", "Allow Accessibility for CodexVoice", "アクセシビリティを許可してください")
      )
      let deadline = Date().addingTimeInterval(180)
      permissionTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) {
        [weak self] timer in
        guard let self = self, Date() < deadline else {
          timer.invalidate()
          return
        }
        guard AXIsProcessTrusted() else { return }
        timer.invalidate()
        self.permissions()
        if !self.busy && self.rec == nil { self.checkAudio() }
      }
      return
    }
    checkAudio()
  }
  private func checkAudio() {
    AVCaptureDevice.requestAccess(for: .audio) { ok in
      DispatchQueue.main.async {
        if !ok {
          self.set(
            "麦克风？",
            tr(
              "请在系统设置中允许 CodexVoice 使用麦克风", "Allow microphone access in System Settings",
              "システム設定でマイクを許可してください"))
          return
        }
        if script("return version")?.stringValue == nil {
          self.set(
            "自动化？",
            tr(
              "请允许 CodexVoice 控制 Ghostty", "Allow CodexVoice to control Ghostty",
              "Ghostty の操作を許可してください"))
          return
        }
        self.set(
          "就绪", tr("权限就绪，按住右 ⌥ 说话", "Ready. Hold right ⌥ in Codex.", "Codex で右 ⌥ を長押し"))
      }
    }
  }
  func releaseEsc() {
    if let k = cancelKey {
      UnregisterEventHotKey(k)
      cancelKey = nil
    }
  }
  @objc func cancel() {

    if rec == nil { queued.removeAll() }
    captions.hide()
    blocked = true
    seq += 1
    releaseEsc()
    if let r = rec {
      r.stop()
      try? fm.removeItem(at: r.url)
      rec = nil
    }
    set("已取消", tr("未发送，按住 右 ⌥重新录音", "Canceled. Hold right ⌥ to retry.", "取消済み。右 ⌥ で再録音"))
  }
  func start() {
    guard !busy, rec == nil else { return }
    guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else {
      checkAudio()
      return
    }
    guard let r = early else {
      set("录音失败", tr("请检查麦克风", "Check microphone", "マイクを確認"))
      return
    }
    early = nil
    initialDraft = ""
    seq += 1
    let token = seq
    rec = r
    // Keep the previous result available until a new transcript is ready.
    let sending = voiceKey.maySubmit(
      ghost: foreground(),
      clientEnabled: ClientOptions.enabled(
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""))
    captions.sending = sending
    captions.show()
    if voiceKey == .direct && !sending {
      captions.badge.stringValue = tr("⌘   仅输入", "⌘   Type only", "⌘   入力のみ")
    }
    preview(r, token)
    RegisterEventHotKey(
      UInt32(kVK_Escape), 0, EventHotKeyID(signature: 0x4356_4f49, id: 2),
      GetApplicationEventTarget(), 0, &cancelKey)
    set(
      "● 录音",
      !sending
        ? tr("松手输入", "Release to insert", "離して入力")
        : tr("松手自动发送 · Esc 取消", "Release to send · Esc to cancel", "離して送信 · Esc で取消"))
    DispatchQueue.main.asyncAfter(deadline: .now() + 180) {
      if self.seq == token && self.rec != nil { self.cancel() }
    }
  }
  func stop() {

    guard let r = rec else { return }
    r.stop(true)
    let isGhost = foreground()
    let direct = voiceKey == .direct
    let background = isGhost && direct
    let field = isGhost ? nil : FieldTarget()
    let target = isGhost ? current() : ("", "")
    let draft = initialDraft
    captions.hide()
    rec = nil
    let url = r.url
    guard let (id, name) = target else {
      try? fm.removeItem(at: url)
      releaseEsc()
      set("未发", tr("松手时未锁定 Ghostty 分屏", "No target pane. Nothing sent.", "対象ペインなし。未送信"))
      return
    }
    releaseEsc()
    let token = seq
    if background { queued.insert(token) } else { busy = true }
    set(
      "转写…",
      !background
        ? tr("请停留在原输入框", "Stay in the same field", "入力欄を移動しないでください")
        : tr(
          "已锁定分屏，可以切换窗口 · 菜单可取消", "Pane captured. Switch windows or cancel from the menu.",
          "対象を記録。メニューから取消可能"))
    // Resolve the session on release, even when another clip is still decoding.
    let identity = SessionSnapshot(name: background ? name : nil)
    finals.async {
      let first = identity.value()
      let text = finalEngine.request("audio", url.path, draft)
      try? fm.removeItem(at: url)
      DispatchQueue.main.async {
        if background {
          guard self.queued.remove(token) != nil else { return }
        } else {
          self.busy = false
          guard token == self.seq else { return }
        }
        func report(_ label: String, _ message: String) {
          if token == self.seq { self.set(label, message) }
        }
        self.pending = text
        guard !text.isEmpty else {
          if !isGhost { self.feedback(tr("未识别出文字", "No speech recognized", "音声認識できません")) }
          report("未发", tr("未识别出可发送的文字", "No usable speech. Nothing sent.", "音声を認識できません。未送信"))
          return
        }
        if !isGhost {
          self.permissions()
          if let field = field, field.insert(text) {
            report("就绪", tr("已请求输入", "Input requested", "入力を要求しました"))
            guard direct else {
              let msg = tr("已尝试输入，未发送", "Input requested, no Return", "入力のみ・未送信")
              report("就绪", msg)
              return
            }
            field.submitIfAllowed(
              text,
              active: {
                token == self.seq && !self.held && (!field.opaque || self.startStamp == field.stamp)
              }
            ) { sent in
              guard token == self.seq && !self.held else { return }
              if sent {
                report("已提交", tr("已发送回车", "Return sent", "Return 送信済み"))
              } else {
                let msg = tr("已请求粘贴，未回车", "Paste requested. No Return.", "貼り付けのみ・未送信")
                if field.opaque { self.feedback(msg) }
                report(
                  "就绪",
                  field.opaque ? msg : tr("已尝试输入，未发送", "Input requested, no Return", "入力のみ・未送信"))
              }
            }
          } else {
            let msg =
              !AXIsProcessTrusted()
              ? tr("麦克风菜单 → 检查权限", "Mic menu → Check permissions", "マイク → 権限を確認")
              : field?.failure ?? tr("未找到输入框，菜单可复制", "No field. Copy from menu.", "入力欄なし。メニューでコピー")
            report("待复制", msg)
            self.feedback(msg)
          }
          return
        }
        if first.isEmpty, !direct || baseTitle(name) == name,
          let (frontID, frontName) = current(), frontID == id,
          stablePaneTitle(frontName) == stablePaneTitle(name),
          !name.contains("\n"), !name.contains("\r")
        {
          let result = script(
            """
            if not frontmost then return false
            set t to focused terminal of selected tab of front window
            if id of t is not \(literal(id)) then return false
            set expected to \(literal(stablePaneTitle(name)))
            set currentTitle to name of t
            if currentTitle is not expected then
              if (length of currentTitle) is not ((length of expected) + 2) then return false
              if (text 2 thru -1 of currentTitle) is not (" " & expected) then return false
              if (id of character 1 of currentTitle) < 10240 or (id of character 1 of currentTitle) > 10495 then return false
            end if
            input text \(literal(text)) to t
            return true
            """)
          if result?.booleanValue == true {
            report("就绪", tr("已输入，未按回车", "Text only. No Return.", "入力のみ・未送信"))
            return
          }
        }
        guard direct else {
          let msg = tr("未能输入，菜单可复制", "Input failed. Copy from menu.", "入力失敗。メニューでコピー")
          report("待复制", msg)
          self.feedback(msg)
          return
        }
        guard !first.isEmpty, let now = title(id), session(now) == first else {
          report(
            "待复制",
            tr(
              "未匹配到原 Codex 会话，菜单可复制", "Session mismatch. Copy from the menu.",
              "セッション不一致。メニューからコピー可能"))
          return
        }
        if baseTitle(name) != name || baseTitle(now) != now {
          if name != baseTitle(name), now != baseTitle(now), baseTitle(name) == baseTitle(now),
            fillQuestion(text, id: id, name: now)
          {
            report(
              "待复制",
              tr(
                "已尝试填入追问，未按回车，请核对", "Check the prompt. Return was not pressed.", "入力を確認してください。未送信です"
              ))
          } else {
            report(
              "待复制",
              tr("问题或窗口已变化，菜单可复制", "Prompt changed. Copy from menu.", "質問が変わりました。メニューからコピー可能"))
          }
          return
        }
        if send(text, id: id, name: now) {
          report(
            "已提交", tr("已向原分屏发送回车，菜单可复制上次转录", "Submitted. Copy from the menu.", "送信済み。メニューからコピー可能"))
        } else {
          report(
            "请核对",
            tr("未确认提交，请检查原分屏，勿重复发送", "Check the original pane before retrying.", "再試行前に元のペインを確認"))
        }
      }
    }
  }
}
signal(SIGPIPE, SIG_IGN)
umask(0o077)
try fm.createDirectory(at: work, withIntermediateDirectories: true)
let voice = Voice()
app.run()
