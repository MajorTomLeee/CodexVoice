import Foundation

func baseTitle(_ name: String) -> String {
  name.replacingOccurrences(
    of: #"^\[\s*[.!]\s*\]\s*Action Required\s*\|\s*"#, with: "", options: .regularExpression)
}
