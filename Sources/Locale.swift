import Foundation

func tr(_ zh: String, _ en: String, _ ja: String) -> String {
  let lang = Locale.preferredLanguages.first ?? "en"
  if lang.hasPrefix("zh") { return zh }
  if lang.hasPrefix("ja") { return ja }
  return en
}
