import Foundation

// Each lane serializes its own requests. Closing stdin stops Python and its model worker.
final class ASRLane {
  private var process: Process?
  private var writer: FileHandle?
  private var reader: FileHandle?
  private let lock = NSLock()
  private func connect() throws {
    if process?.isRunning == true { return }
    let child = Process()
    let inPipe = Pipe()
    let outPipe = Pipe()
    child.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
    child.arguments = ["-B", Bundle.main.path(forResource: "worker", ofType: "py")!, "serve"]
    child.standardInput = inPipe
    child.standardOutput = outPipe
    child.standardError = FileHandle.nullDevice
    try child.run()
    process = child
    writer = inPipe.fileHandleForWriting
    reader = outPipe.fileHandleForReading
  }
  func request(_ kind: String, _ path: String, _ draft: String = "") -> String {
    lock.lock()
    defer { lock.unlock() }
    do {
      try connect()
      var line = try JSONEncoder().encode([kind, path, draft])
      line.append(10)
      try writer?.write(contentsOf: line)
      var result = Data()
      while result.count < 1_048_576, let data = reader?.availableData, !data.isEmpty {
        result.append(data)
        if result.last == 10 { return try JSONDecoder().decode(String.self, from: result) }
      }
    } catch {}
    try? writer?.close()
    process?.terminate()
    process = nil
    return ""
  }
}
let previewEngine = ASRLane()
let finalEngine = ASRLane()
