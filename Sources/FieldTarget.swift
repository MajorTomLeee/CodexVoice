import ApplicationServices
import Cocoa

// Only explicit per-app opt-in can submit outside Ghostty.
final class ClientOptions: NSObject {
  static let bundles = [
    "com.electron.lark": "飞书 / Lark", "com.openai.chat": "ChatGPT", "com.openai.codex": "Codex",
    "com.anthropic.claudefordesktop": "Claude", "com.tencent.xinWeChat": "微信 / WeChat",
  ]
  static let lark = "com.electron.lark"
  static func key(_ id: String) -> String {
    id == lark ? "submit.larkAfterPaste" : "submit." + id
  }
  static func enabled(_ id: String) -> Bool {
    bundles[id] != nil && UserDefaults.standard.bool(forKey: Self.key(id))
  }
  func attach(_ parent: NSMenu) {
    let root = parent.addItem(
      withTitle: tr("客户端回车发送", "Send Return in apps", "アプリで送信"), action: nil, keyEquivalent: "")
    let menu = NSMenu()
    menu.addItem(
      withTitle: tr("仅原窗口保持前台时生效", "Original window must stay active", "元の画面でのみ有効"), action: nil,
      keyEquivalent: "")
    for (id, label) in Self.bundles.sorted(by: { $0.value < $1.value }) {
      let item = menu.addItem(withTitle: label, action: #selector(toggle(_:)), keyEquivalent: "")
      item.target = self
      item.representedObject = id
      item.state = Self.enabled(id) ? .on : .off
    }
    root.submenu = menu
  }
  @objc func toggle(_ item: NSMenuItem) {
    guard let id = item.representedObject as? String else { return }
    let on = !Self.enabled(id)
    if on {
      let alert = NSAlert()
      alert.messageText = tr(
        "在此应用中，右 ⌘ 松手后按回车？", "Press Return after right ⌘ in this app?", "右 ⌘ で Return を送信しますか？")
      alert.informativeText =
        item.title + " — "
        + tr(
          "仅在空白聊天输入框中使用。请保持对话不变。无法确认完整内容时只粘贴，回车也可能触发应用中的其他操作。",
          "Use an empty chat box. Stay in that conversation. Return may activate other actions. Unverified text is only pasted.",
          "空の入力欄でのみ使用してください。内容を確認できない場合は貼り付けのみです。")
      if id == Self.lark {
        alert.informativeText = tr(
          "仅在飞书空白聊天框使用。飞书可能只提供窗口信息，无法核对收件人和内容。粘贴命令成功后会按回车，已有草稿也可能发出。请保持聊天不变。",
          "Use an empty Lark chat. If only the window is accessible, Return follows a successful Paste command without verifying the recipient or text. Existing drafts could be sent. Stay in the same chat.",
          "空のチャットで使用してください。宛先や内容を確認できなくても貼り付け操作後に Return を押すため、既存の下書きも送信される可能性があります。")
      }
      alert.addButton(withTitle: tr("取消", "Cancel", "取消"))
      alert.addButton(withTitle: tr("启用", "Enable", "有効化"))
      guard alert.runModal() == .alertSecondButtonReturn else { return }
    }
    UserDefaults.standard.set(on, forKey: Self.key(id))
    item.state = on ? .on : .off
  }
}

final class FieldTarget {
  let appID: String
  let opaque: Bool
  let wantsReturn: Bool
  private var pasteChange: Int?
  private var menuPaste = false
  static func inputStamp() -> [UInt32] {
    [CGEventType.keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel].map {
      CGEventSource.counterForEventType(.combinedSessionState, eventType: $0)
    }
  }
  let stamp = FieldTarget.inputStamp()
  let pid: pid_t
  let field: AXUIElement
  let window: AXUIElement
  let title: String
  let range: NSValue?
  static func attribute(_ e: AXUIElement, _ key: String) -> CFTypeRef? {
    var result: CFTypeRef?
    guard AXUIElementCopyAttributeValue(e, key as CFString, &result) == .success else { return nil }
    return result
  }
  static func element(_ e: AXUIElement, _ key: String) -> AXUIElement? {
    guard let a = attribute(e, key), CFGetTypeID(a) == AXUIElementGetTypeID() else { return nil }
    return (a as! AXUIElement)
  }
  static func selection(_ e: AXUIElement) -> NSValue? {
    guard let value = attribute(e, kAXSelectedTextRangeAttribute),
      CFGetTypeID(value) == AXValueGetTypeID()
    else { return nil }
    var r = CFRange()
    guard AXValueGetValue(value as! AXValue, .cfRange, &r) else { return nil }
    return NSValue(range: NSRange(location: r.location, length: r.length))
  }
  init?() {
    guard AXIsProcessTrusted(), let app = NSWorkspace.shared.frontmostApplication else {
      return nil
    }
    let target = AXUIElementCreateApplication(app.processIdentifier)
    AXUIElementSetMessagingTimeout(target, 0.25)
    let identifier = app.bundleIdentifier ?? ""
    let isLark = identifier == "com.electron.lark"
    let windows = Self.attribute(target, kAXWindowsAttribute) as? [AXUIElement]
    guard
      let w = Self.element(target, kAXFocusedWindowAttribute) ?? Self.element(
        target, kAXMainWindowAttribute) ?? (isLark && windows?.count == 1 ? windows?.first : nil)
    else { return nil }
    let e = Self.element(target, kAXFocusedUIElementAttribute) ?? w
    let role = Self.attribute(e, kAXRoleAttribute) as? String ?? ""
    guard Self.attribute(e, kAXSubroleAttribute) as? String != "AXSecureTextField",
      Self.attribute(e, "AXProtectedContent") as? Bool != true
    else { return nil }
    opaque = !["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"].contains(role)
    guard !opaque || (isLark && ["AXWindow", "AXGroup", "AXWebArea", "AXUnknown"].contains(role))
    else { return nil }
    appID = identifier
    wantsReturn =
      ClientOptions.enabled(identifier)
      && ((isLark && role == "AXWindow")
        || (role == "AXTextArea" && (Self.attribute(e, kAXValueAttribute) as? String) == ""))
    pid = app.processIdentifier
    field = e
    window = w
    title = Self.attribute(w, kAXTitleAttribute) as? String ?? ""
    range = Self.selection(e)
  }
  func matches(_ after: Bool = false) -> Bool {
    guard let now = FieldTarget() else { return false }
    return pid == now.pid && CFEqual(field, now.field) && CFEqual(window, now.window)
      && title == now.title && (after || range == now.range) && (after || stamp == now.stamp)
  }
  private func pasteItem() -> AXUIElement? {
    guard let bar = Self.element(AXUIElementCreateApplication(pid), kAXMenuBarAttribute) else {
      return nil
    }
    func children(_ e: AXUIElement) -> [AXUIElement] {
      Self.attribute(e, kAXChildrenAttribute) as? [AXUIElement] ?? []
    }
    for top in children(bar) {
      guard let menu = children(top).first else { continue }
      for item in children(menu)
      where
        (Self.attribute(item, "AXMenuItemCmdChar") as? String)?.uppercased() == "V"
        && Self.attribute(item, "AXMenuItemCmdModifiers") as? Int == 0
        && Self.attribute(item, kAXEnabledAttribute) as? Bool == true
      {
        return item
      }
    }
    return nil
  }
  private(set) var failure = tr(
    "输入位置已变化，菜单可复制", "Target changed. Copy from menu.", "入力先が変更されました。メニューでコピー")
  func insert(_ text: String) -> Bool {
    guard matches() else { return false }
    var canSet: DarwinBoolean = false
    if !opaque && appID != "com.electron.lark"
      && AXUIElementIsAttributeSettable(field, kAXSelectedTextAttribute as CFString, &canSet)
        == .success
      && canSet.boolValue
    {
      return AXUIElementSetAttributeValue(
        field, kAXSelectedTextAttribute as CFString, text as CFString) == .success
    }
    // Terminal and Electron controls can expose a selection but no writable AXSelectedText.
    guard
      let down = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: true),
      let up = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: false)
    else { return false }
    failure = tr("剪贴板忙，菜单可复制", "Clipboard busy. Copy from menu.", "クリップボード使用中。メニューでコピー")
    let board = NSPasteboard.general
    let before = board.changeCount
    let old = board.pasteboardItems ?? []
    var saved: [NSPasteboardItem] = []
    for item in old {
      let copy = NSPasteboardItem()
      for type in item.types {
        guard let data = item.data(forType: type), copy.setData(data, forType: type) else {
          return false
        }
      }
      saved.append(copy)
    }
    guard matches(), board.changeCount == before else { return false }
    board.clearContents()
    let ok = board.setString(text, forType: .string)
    let change = board.changeCount
    let lark = appID == "com.electron.lark"
    let item = lark && ok ? pasteItem() : nil
    failure = tr(
      "输入位置或按键已变化，菜单可复制", "Target or keys changed. Copy from menu.", "入力先またはキー変更。メニューでコピー")
    let deliver =
      ok && matches() && board.changeCount == change
      && NSEvent.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty
    defer {
      DispatchQueue.main.asyncAfter(deadline: .now() + (lark ? 1.2 : 0.6)) {
        if board.changeCount == change {
          board.clearContents()
          if !saved.isEmpty { board.writeObjects(saved) }
        }
      }
    }
    if deliver {
      down.flags = .maskCommand
      up.flags = .maskCommand
      if let item = item {
        // A timeout can mean that paste already happened. Never retry blindly.
        failure = tr("粘贴未确认，请检查输入框", "Check whether paste worked", "貼り付けを確認してください")
        menuPaste = AXUIElementPerformAction(item, kAXPressAction as CFString) == .success
        if menuPaste { pasteChange = change }
        return menuPaste
      }
      if lark {
        guard CGPreflightPostEventAccess() else {
          failure = tr(
            "请允许 CodexVoice 使用辅助功能", "Allow Accessibility for CodexVoice", "アクセシビリティを許可してください")
          return false
        }
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
      } else {
        down.postToPid(pid)
        up.postToPid(pid)
      }
    }
    return deliver
  }

  func submitIfAllowed(
    _ text: String, active: @escaping () -> Bool, completion: @escaping (Bool) -> Void
  ) {
    guard wantsReturn else {
      completion(false)
      return
    }
    let after = Self.inputStamp()
    if opaque && (!menuPaste || after != stamp) {
      completion(false)
      return
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + (opaque ? 0.55 : 0.32)) {
      guard active(), self.matches(true), ClientOptions.enabled(self.appID),
        CGPreflightPostEventAccess(),
        NSEvent.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty,
        Self.inputStamp() == after,
        self.opaque
          ? (self.appID == ClientOptions.lark
            && self.pasteChange == NSPasteboard.general.changeCount
            && NSPasteboard.general.string(forType: .string) == text)
          : (Self.attribute(self.field, kAXValueAttribute) as? String) == text,
        let down = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: true),
        let up = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: false)
      else {
        completion(false)
        return
      }
      down.flags = []
      up.flags = []
      down.postToPid(self.pid)
      up.postToPid(self.pid)
      completion(true)
    }
  }
}
