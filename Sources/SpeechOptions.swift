import Cocoa

/// Shared with the Handy hook, so neither app has to restart.
final class SpeechOptions: NSObject, NSMenuDelegate {
  private let menu = NSMenu()
  private let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
    "Library/Application Support/com.pais.handy/hooks")
  private var choices: [(String, String)] = []
  private var loading = false
  private let defaults = [
    "preview": "handy-computer/SenseVoiceSmall-gguf/SenseVoiceSmall-Q8_0.gguf",
    "final": "handy-computer/Qwen3-ASR-0.6B-gguf/Qwen3-ASR-0.6B-Q8_0.gguf",
  ]
  func attach(_ parent: NSMenu) {
    let item = NSMenuItem(
      title: tr("模型与口癖", "Models & fillers", "モデルとフィラー"), action: nil, keyEquivalent: "")
    item.submenu = menu
    menu.delegate = self
    parent.addItem(item)
    refresh()
  }
  @objc private func refresh() {
    if loading { return }
    loading = true
    DispatchQueue.global().async {
      let p = Process()
      let pipe = Pipe()
      let helper = work.appendingPathComponent("VoiceASR.app/Contents/MacOS/handy")
      p.executableURL = FileManager.default.isExecutableFile(atPath:helper.path) ? helper : URL(fileURLWithPath: "/Applications/Handy.app/Contents/MacOS/handy")
      p.arguments = ["--list-models", "--json"]
      p.standardOutput = pipe
      p.standardError = FileHandle.nullDevice
      var items: [(String, String)] = []
      do {
        try p.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        if let models = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
          for m in models where m["is_downloaded"] as? Bool == true {
            if let id = m["id"] as? String, let name = m["name"] as? String {
              items.append((id, name + " · " + String(id.split(separator: "/").last ?? "")))
            }
          }
        }
      } catch {}
      let result = items
      DispatchQueue.main.async {
        self.choices = result
        self.loading = false
        self.menuNeedsUpdate(self.menu)
      }
    }
  }
  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    for role in ["preview", "final"] {
      let current =
        (try? String(contentsOf: folder.appendingPathComponent("voice-" + role), encoding: .utf8))
        ?? defaults[role]!
      let label =
        role == "preview"
        ? tr("右 ⌥ 字幕", "Right ⌥ captions", "右 ⌥ 字幕")
        : tr("终稿复核 · 两种模式", "Final pass · both modes", "最終認識 · 両モード")
      let item = NSMenuItem(title: label, action: nil, keyEquivalent: "")
      let child = NSMenu()
      for (id, name) in choices {
        let option = child.addItem(
          withTitle: name, action: #selector(selectModel(_:)), keyEquivalent: "")
        option.target = self
        option.representedObject = [role, id]
        option.state = current == id ? .on : .off
      }
      item.submenu = child
      menu.addItem(item)
    }
    let reload = menu.addItem(
      withTitle: tr("刷新 Handy 模型", "Reload Handy models", "Handy モデルを再読込"),
      action: #selector(refresh), keyEquivalent: "")
    reload.target = self
    menu.addItem(.separator())
    let toggle = menu.addItem(
      withTitle: tr("清理中文口癖和重复词", "Clean Chinese fillers and repeats", "中国語のフィラー・重複を削除"),
      action: #selector(toggleFillers), keyEquivalent: "")
    toggle.target = self
    toggle.state =
      FileManager.default.fileExists(atPath: folder.appendingPathComponent("keep-fillers").path)
      ? .off : .on
  }
  @objc private func toggleFillers() {
    let url = folder.appendingPathComponent("keep-fillers")
    do {
      if FileManager.default.fileExists(atPath: url.path) {
        try FileManager.default.removeItem(at: url)
      } else {
        try Data().write(to: url, options: .atomic)
      }
    } catch { NSApp.presentError(error) }
  }
  @objc private func selectModel(_ sender: NSMenuItem) {
    guard let pair = sender.representedObject as? [String], pair.count == 2,
      defaults[pair[0]] != nil
    else { return }
    do {
      try pair[1].write(
        to: folder.appendingPathComponent("voice-" + pair[0]), atomically: true, encoding: .utf8)
    } catch { NSApp.presentError(error) }
  }
}
