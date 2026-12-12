import Cocoa

enum InputScreen {
  // Accessibility and Quartz start at the primary display's top left. AppKit uses its bottom left.
  static func index(of rect: CGRect, in frames: [CGRect]) -> Int? {
    guard let primary = frames.first, rect.height > 0, rect.width >= 0,
      rect.midX.isFinite, rect.midY.isFinite
    else { return nil }
    let target = CGRect(
      x: rect.minX, y: primary.maxY - rect.maxY, width: max(1, rect.width), height: rect.height)
    var best: Int?
    var area: CGFloat = 0
    for (i, frame) in frames.enumerated() {
      let visible = target.intersection(frame)
      if visible.isNull { continue }
      let score = visible.width * visible.height
      if score > area {
        area = score
        best = i
      }
    }
    return best
  }

  private static func frame(_ element: AXUIElement) -> CGRect? {
    guard let p = FieldTarget.attribute(element, kAXPositionAttribute),
      let s = FieldTarget.attribute(element, kAXSizeAttribute),
      CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID()
    else { return nil }
    var origin = CGPoint.zero
    var size = CGSize.zero
    guard AXValueGetValue(p as! AXValue, .cgPoint, &origin),
      AXValueGetValue(s as! AXValue, .cgSize, &size), size.width > 0, size.height > 0
    else { return nil }
    return CGRect(origin: origin, size: size)
  }

  private static func caret(_ field: AXUIElement) -> CGRect? {
    guard let range = FieldTarget.attribute(field, kAXSelectedTextRangeAttribute),
      CFGetTypeID(range) == AXValueGetTypeID()
    else { return nil }
    var result: CFTypeRef?
    guard
      AXUIElementCopyParameterizedAttributeValue(
        field, kAXBoundsForRangeParameterizedAttribute as CFString, range, &result) == .success,
      let result = result, CFGetTypeID(result) == AXValueGetTypeID()
    else { return nil }
    var box = CGRect.zero
    guard AXValueGetValue(result as! AXValue, .cgRect, &box), box.height > 0 else { return nil }
    return box
  }

  static func locate(pid: pid_t, frames: [CGRect]) -> Int? {
    if frames.count == 1 { return 0 }
    if AXIsProcessTrusted() {
      let app = AXUIElementCreateApplication(pid)
      AXUIElementSetMessagingTimeout(app, 0.06)
      let window =
        FieldTarget.element(app, kAXFocusedWindowAttribute)
        ?? FieldTarget.element(app, kAXMainWindowAttribute)
      let bounds = window.flatMap(frame)
      if let field = FieldTarget.element(app, kAXFocusedUIElementAttribute) {
        AXUIElementSetMessagingTimeout(field, 0.06)
        if let cursor = caret(field),
          bounds?.contains(CGPoint(x: cursor.midX, y: cursor.midY)) != false,
          let i = index(of: cursor, in: frames)
        {
          return i
        }
        if let fieldBox = frame(field) {
          let clipped = bounds.map { fieldBox.intersection($0) } ?? fieldBox
          if !clipped.isNull, let i = index(of: clipped, in: frames) { return i }
        }
      }
      if let bounds = bounds, let i = index(of: bounds, in: frames) { return i }
    }
    // Some Electron apps expose no focused element. Read only window geometry.
    if let windows = CGWindowListCopyWindowInfo(
      [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
    {
      for entry in windows
      where entry[kCGWindowOwnerPID as String] as? pid_t == pid
        && entry[kCGWindowLayer as String] as? Int == 0
      {
        if let raw = entry[kCGWindowBounds as String] as? NSDictionary,
          let rect = CGRect(dictionaryRepresentation: raw), let i = index(of: rect, in: frames)
        {
          return i
        }
      }
    }
    return nil
  }
}
