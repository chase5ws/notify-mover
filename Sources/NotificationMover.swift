import AppKit
import ApplicationServices

final class NotificationMover {
    static let auto = "auto"
    static let bundleID = "com.apple.notificationcenterui"

    var display: String?
    var onMove: (String, AXError) -> Void
    private var observer: AXObserver?
    private var observedPid: pid_t = 0
    private var timer: Timer?

    init(display: String?, onMove: @escaping (String, AXError) -> Void = { _, _ in }) {
        self.display = display
        self.onMove = onMove
    }

    static func origin(window: CGSize, target: CGRect) -> CGPoint {
        CGPoint(x: target.maxX - window.width, y: target.minY)
    }

    static func pick(_ display: String?, names: [String]) -> Int? {
        guard let display, names.count > 1 else { return nil }
        if display == auto { return 1 }
        guard let i = names.firstIndex(of: display), i > 0 else { return nil }
        return i
    }

    static func bounds(_ screen: NSScreen) -> CGRect? {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID).map { CGDisplayBounds($0) }
    }

    func start(interval: TimeInterval = 0.5) {
        guard timer == nil else { return }
        let t = Timer(timeInterval: interval, repeats: true) { [weak self] _ in self?.sweep() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        sweep()
    }

    func sweep() {
        let screens = NSScreen.screens
        guard AXIsProcessTrusted(),
              let i = Self.pick(display, names: screens.map(\.localizedName)),
              let target = Self.bounds(screens[i]),
              let center = NSRunningApplication.runningApplications(withBundleIdentifier: Self.bundleID).first else { return }
        let app = AXUIElementCreateApplication(center.processIdentifier)
        AXUIElementSetMessagingTimeout(app, 1)
        if observedPid != center.processIdentifier { observe(app, center.processIdentifier) }
        for window in Self.value(app, kAXWindowsAttribute) as? [AXUIElement] ?? [] {
            guard Self.value(window, kAXSubroleAttribute) as? String == "AXSystemDialog",
                  let p = Self.value(window, kAXPositionAttribute), let s = Self.value(window, kAXSizeAttribute) else { continue }
            var now = CGPoint.zero, size = CGSize.zero
            guard AXValueGetValue(p as! AXValue, .cgPoint, &now), AXValueGetValue(s as! AXValue, .cgSize, &size) else { continue }
            var to = Self.origin(window: size, target: target)
            guard abs(now.x - to.x) >= 1 || abs(now.y - to.y) >= 1, let v = AXValueCreate(.cgPoint, &to) else { continue }
            onMove(screens[i].localizedName, AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, v))
        }
    }

    private func observe(_ app: AXUIElement, _ pid: pid_t) {
        if let old = observer { CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(old), .commonModes) }
        observer = nil
        observedPid = 0
        var made: AXObserver?
        let callback: AXObserverCallback = { _, _, _, context in
            guard let context else { return }
            Unmanaged<NotificationMover>.fromOpaque(context).takeUnretainedValue().sweep()
        }
        guard AXObserverCreate(pid, callback, &made) == .success, let made else { return }
        let me = Unmanaged.passUnretained(self).toOpaque()
        guard AXObserverAddNotification(made, app, kAXWindowCreatedNotification as CFString, me) == .success else { return }
        AXObserverAddNotification(made, app, kAXLayoutChangedNotification as CFString, me)
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(made), .commonModes)
        observer = made
        observedPid = pid
    }

    deinit {
        timer?.invalidate()
        if let observer { CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes) }
    }

    private static func value(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
        var v: CFTypeRef?
        return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
    }
}
