import CoreGraphics
import Foundation

@main
enum Unit {
    static func main() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { print("\(ok ? "ok" : "FAIL") \(name)"); if !ok { failed += 1 } }
        let hd = CGSize(width: 1920, height: 1080)
        typealias M = NotificationMover
        check("right display", M.origin(window: hd, target: CGRect(x: 1920, y: 0, width: 1920, height: 1080)) == CGPoint(x: 1920, y: 0))
        check("left display", M.origin(window: hd, target: CGRect(x: -2560, y: -200, width: 2560, height: 1440)) == CGPoint(x: -1920, y: -200))
        check("narrow display aligns right edge", M.origin(window: hd, target: CGRect(x: 1920, y: 0, width: 1280, height: 720)) == CGPoint(x: 1280, y: 0))
        check("auto picks second display", M.pick("auto", names: ["A", "B", "C"]) == 1)
        check("named display", M.pick("C", names: ["A", "B", "C"]) == 2)
        check("main display is left alone", M.pick("A", names: ["A", "B"]) == nil)
        check("missing display is left alone", M.pick("X", names: ["A", "B"]) == nil)
        check("single display is left alone", M.pick("auto", names: ["A"]) == nil)
        check("off", M.pick(nil, names: ["A", "B"]) == nil)
        let two = [CGRect(x: 0, y: 0, width: 1920, height: 1080), CGRect(x: 1920, y: 0, width: 1920, height: 1080)]
        let onSecond = CGPoint(x: 2500, y: 500)
        check("active is not a fixed display", M.pick("active", names: ["A", "B"]) == nil)
        check("in use: pointer's display", M.inUse(pointer: onSecond, screens: two, dark: []) == 1)
        check("in use: not a dark display", M.inUse(pointer: onSecond, screens: two, dark: [1]) == 0)
        check("in use: all dark", M.inUse(pointer: onSecond, screens: two, dark: [0, 1]) == 0)
        check("follow: first look", M.follow(ids: ["a"], seen: nil, now: 1, inUse: 0, dark: []) == 0)
        check("follow: new notification", M.follow(ids: ["a", "b"], seen: ["a"], now: 1, inUse: 0, dark: []) == 0)
        check("follow: replaced notification", M.follow(ids: ["b"], seen: ["a"], now: 1, inUse: 0, dark: []) == 0)
        check("follow: showing ones stay", M.follow(ids: ["a"], seen: ["a"], now: 1, inUse: 0, dark: []) == 1)
        check("follow: dismissing one stays", M.follow(ids: ["a"], seen: ["a", "b"], now: 1, inUse: 0, dark: []) == 1)
        check("follow: empty goes along", M.follow(ids: [], seen: [], now: 1, inUse: 0, dark: []) == 0)
        check("follow: leaves a dark display", M.follow(ids: ["a"], seen: ["a"], now: 1, inUse: 0, dark: [1]) == 0)
        check("follow: off every display", M.follow(ids: ["a"], seen: ["a"], now: nil, inUse: 0, dark: []) == 0)
        exit(failed == 0 ? 0 : 1)
    }
}
