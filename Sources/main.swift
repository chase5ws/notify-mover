import AppKit
import ApplicationServices

setbuf(stdout, nil)
let args = Array(CommandLine.arguments.dropFirst())
if args.contains("--list") {
    for (i, s) in NSScreen.screens.enumerated() { print("\(s.localizedName)\(i == 0 ? "\t(main)" : "")") }
    exit(0)
}
if args.contains("--check") {
    print(AXIsProcessTrusted() ? "trusted" : "not_trusted")
    exit(0)
}
var display = NotificationMover.auto
if let i = args.firstIndex(of: "--display") {
    guard i + 1 < args.count else {
        FileHandle.standardError.write(Data("usage: NotifyMover [--display <name>|auto|active] [--list] [--check]\n".utf8))
        exit(64)
    }
    display = args[i + 1]
}
func log(_ s: String) { print("\(ISO8601DateFormatter().string(from: Date())) \(s)") }

let ask = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
log(AXIsProcessTrustedWithOptions(ask) ? "ready, display: \(display)" : "waiting for Accessibility permission")
let mover = NotificationMover(display: display) { name, r in
    log(r == .success ? "moved to \(name)" : "could not move: \(r.rawValue)")
}
mover.isDark = { s in
    (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID).map { CGDisplayIsAsleep($0) != 0 } ?? false
}
NSApplication.shared.setActivationPolicy(.prohibited)
mover.start()
NSApplication.shared.run()
