import Cocoa

enum Skin: Int, CaseIterable {
  case graphite, paper, ocean, plum
  var name: String {
    switch self {
    case .graphite: return tr("石墨", "Graphite", "墨")
    case .paper: return tr("暖纸", "Paper", "和紙")
    case .ocean: return tr("深海", "Ocean", "深海")
    case .plum: return tr("暮紫", "Plum", "藤紫")
    }
  }
  var palette: (base: Int, ink: Int, accent: Int, radius: CGFloat) {
    switch self {
    case .graphite: return (0x151719, 0xFAFBFC, 0x64E3BE, 16)
    case .paper: return (0xFFF8E9, 0x30261D, 0x964719, 10)
    case .ocean: return (0x082843, 0xF2FBFF, 0x65DAFF, 22)
    case .plum: return (0x34223F, 0xFFF7FF, 0xFFABD7, 18)
    }
  }
  func color(_ rgb: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(
      srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
      blue: CGFloat(rgb & 255) / 255, alpha: alpha)
  }
  func apply(
    _ box: NSView, _ badge: NSTextField, _ hint: NSTextField, _ line: NSTextField, _ opacity: Int
  ) {
    let p = palette
    box.layer?.cornerRadius = p.radius
    box.layer?.cornerCurve = .continuous
    box.layer?.backgroundColor = color(p.base, CGFloat(opacity) / 100).cgColor
    box.layer?.borderWidth = 1
    box.layer?.borderColor = color(p.accent, 0.32).cgColor
    badge.textColor = color(p.accent)
    hint.textColor = color(p.ink, 0.82)
    line.textColor = color(p.ink)
  }
}
