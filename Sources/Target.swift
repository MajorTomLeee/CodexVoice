import Foundation

func baseTitle(_ name: String) -> String {
  name.replacingOccurrences(
    of: #"^\[\s*[.!]\s*\]\s*Action Required\s*\|\s*"#, with: "", options: .regularExpression)
}

// Device-dependent masks from IOLLEvent.h. Reject other modifiers and key chords.
enum VoiceKey: UInt64 {
  case dictate = 0x40
  case direct = 0x10

  static func pressed(_ flags: UInt64) -> VoiceKey? {
    VoiceKey(rawValue: flags & 0x50)
  }
  func conflict(_ flags: UInt64) -> Bool {
    let forbidden: UInt64 = self == .direct ? 0x008e_206f : 0x0096_203f
    return flags & forbidden != 0
  }
  func maySubmit(ghost: Bool, clientEnabled: Bool) -> Bool {
    self == .direct && (ghost || clientEnabled)
  }
}

func stablePaneTitle(_ name: String) -> String {
  name.replacingOccurrences(of: "^[⠀-⣿]+ +", with: "", options: .regularExpression)
}
