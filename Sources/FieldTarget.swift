import ApplicationServices
import Cocoa

// Other apps get foreground-only dictation. Never synthesize Return.
final class FieldTarget {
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
    guard let w = Self.element(target, kAXFocusedWindowAttribute),
      let e = Self.element(target, kAXFocusedUIElementAttribute),
      let role = Self.attribute(e, kAXRoleAttribute) as? String,
      ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField", "AXWebArea"].contains(role),
      Self.attribute(e, kAXSubroleAttribute) as? String != "AXSecureTextField",
      Self.attribute(e, "AXProtectedContent") as? Bool != true
    else { return nil }
    pid = app.processIdentifier
    field = e
    window = w
    title = Self.attribute(w, kAXTitleAttribute) as? String ?? ""
    range = Self.selection(e)
  }
  func matches() -> Bool {
    guard let now = FieldTarget() else { return false }
    return pid == now.pid && CFEqual(field, now.field) && CFEqual(window, now.window)
      && title == now.title && range == now.range
  }
  func insert(_ text: String) -> Bool {
    guard matches() else { return false }
    var canSet: DarwinBoolean = false
    if AXUIElementIsAttributeSettable(field, kAXSelectedTextAttribute as CFString, &canSet)
      == .success && canSet.boolValue
    {
      return AXUIElementSetAttributeValue(
        field, kAXSelectedTextAttribute as CFString, text as CFString) == .success
    }
    // Terminal and Electron controls can expose a selection but no writable AXSelectedText.
    guard Self.attribute(field, kAXRoleAttribute) as? String != "AXWebArea",
      let down = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: true),
      let up = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: false)
    else { return false }
    let board = NSPasteboard.general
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
    guard matches() else { return false }
    board.clearContents()
    let ok = board.setString(text, forType: .string)
    let change = board.changeCount
    let deliver = ok && matches() && board.changeCount == change
    if deliver {
      down.flags = .maskCommand
      up.flags = .maskCommand
      down.postToPid(pid)
      up.postToPid(pid)
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
      if board.changeCount == change {
        board.clearContents()
        if !saved.isEmpty { board.writeObjects(saved) }
      }
    }
    return deliver
  }
}
