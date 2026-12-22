// RedQuit: clicking a window's red button quits the app once no windows are left.
import AppKit
import ApplicationServices

let neverQuit: Set<String> = ["com.apple.finder", "dev.local.RedQuit"]
func excluded(_ id: String) -> Bool {
    neverQuit.contains(id) || (UserDefaults.standard.stringArray(forKey: "exclude") ?? []).contains(id)
}
func log(_ s: String) { NSLog("RedQuit: %@", s) }

func attr(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}

/// nil means the app did not answer, which must never be read as "no windows".
func axWindows(_ pid: pid_t) -> [AXUIElement]? {
    let app = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(app, 1)
    var v: CFTypeRef?
    switch AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &v) {
    case .success: return v as? [AXUIElement]
    case .noValue: return []
    default: return nil
    }
}

// Accessibility only lists windows on the Space in view (minimized ones included), so ask
// the window server about the others. A closed window that an app keeps in memory still
// reports the Space it was on, so only windows on Spaces that are not in view are counted.
typealias ConnFn = @convention(c) () -> Int32
typealias SpacesFn = @convention(c) (Int32, Int32, CFArray) -> Unmanaged<CFArray>?
typealias DisplaysFn = @convention(c) (Int32) -> Unmanaged<CFArray>?
let skylight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)

/// nil means it could not be worked out, and the app is then left running.
func windowsOnOtherSpaces(_ pid: pid_t) -> Int? {
    guard let c = dlsym(skylight, "CGSMainConnectionID"),
          let s = dlsym(skylight, "CGSCopySpacesForWindows"),
          let d = dlsym(skylight, "CGSCopyManagedDisplaySpaces"),
          let all = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]]
    else { return nil }
    let conn = unsafeBitCast(c, to: ConnFn.self)()
    let spacesOf = unsafeBitCast(s, to: SpacesFn.self)
    let displays = unsafeBitCast(d, to: DisplaysFn.self)(conn)?.takeRetainedValue() as? [[String: Any]] ?? []
    let inView = Set(displays.compactMap { (($0["Current Space"] as? [String: Any])?["id64"] as? NSNumber)?.int64Value })
    guard !inView.isEmpty else { return nil }
    return all.filter { w in
        guard (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == pid,
              (w[kCGWindowLayer as String] as? NSNumber)?.intValue == 0,
              let b = w[kCGWindowBounds as String] as? [String: Any],
              let r = CGRect(dictionaryRepresentation: b as CFDictionary), r.width >= 100, r.height >= 100,
              let n = w[kCGWindowNumber as String] as? NSNumber else { return false }
        let on = Set((spacesOf(conn, 7, [n] as CFArray)?.takeRetainedValue() as? [NSNumber] ?? []).map(\.int64Value))
        return !on.isEmpty && on.isDisjoint(with: inView)
    }.count
}

struct Press { let app: NSRunningApplication; let window: AXUIElement; let frame: CGRect }

func closeButton(at p: CGPoint) -> Press? {
    let system = AXUIElementCreateSystemWide()
    AXUIElementSetMessagingTimeout(system, 1)
    var hit: AXUIElement?
    guard AXUIElementCopyElementAtPosition(system, Float(p.x), Float(p.y), &hit) == .success, let b = hit,
          attr(b, kAXSubroleAttribute) as? String == kAXCloseButtonSubrole,
          let w = attr(b, kAXWindowAttribute) ?? attr(b, kAXParentAttribute),
          CFGetTypeID(w) == AXUIElementGetTypeID() else { return nil }
    var pid: pid_t = 0
    guard AXUIElementGetPid(b, &pid) == .success, let app = NSRunningApplication(processIdentifier: pid),
          app.activationPolicy == .regular, let id = app.bundleIdentifier, !excluded(id) else { return nil }
    return Press(app: app, window: w as! AXUIElement, frame: CGRect(x: p.x - 12, y: p.y - 12, width: 24, height: 24))
}

/// Looks every 0.15 s, slowing down after 2 s, and gives up after 20 s (time for a "Save?" sheet).
/// Needs two empty readings in a row, so an app swapping one window for another is not quit.
func watch(_ p: Press, since start: Date = Date(), emptyBefore: Bool = false) {
    let waited = Date().timeIntervalSince(start)
    guard waited < 20 else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + (waited < 2 ? 0.15 : 0.4)) {
        let pid = p.app.processIdentifier
        guard !p.app.isTerminated else { return }
        guard let open = axWindows(pid), !open.contains(where: { CFEqual($0, p.window) }) else {
            return watch(p, since: start)                  // no answer, or not closed yet
        }
        guard open.isEmpty else { return }                 // other windows remain
        guard windowsOnOtherSpaces(pid) == 0 else {        // may be mid-animation: look for 2 s
            if waited < 2 { watch(p, since: start) }
            return
        }
        guard emptyBefore else { return watch(p, since: start, emptyBefore: true) }
        log("quitting \(p.app.bundleIdentifier ?? "?")")
        _ = p.app.terminate()                              // polite quit, never a force quit
    }
}

if CommandLine.arguments.contains("--list") {              // read-only diagnostic
    print("accessibility: \(AXIsProcessTrusted())")
    for a in NSWorkspace.shared.runningApplications where a.activationPolicy == .regular {
        let ax = axWindows(a.processIdentifier).map { String($0.count) } ?? "no answer"
        let sp = windowsOnOtherSpaces(a.processIdentifier).map(String.init) ?? "unavailable"
        print("\(a.bundleIdentifier ?? "?")  this Space=\(ax)  other Spaces=\(sp)")
    }
    exit(0)
}

// Test: presses the red button of one of the app's windows and reports whether the app quit.
if let i = CommandLine.arguments.firstIndex(of: "--test"), i + 1 < CommandLine.arguments.count {
    guard let a = NSRunningApplication.runningApplications(withBundleIdentifier: CommandLine.arguments[i + 1]).first,
          let w = axWindows(a.processIdentifier)?.first, let b = attr(w, kAXCloseButtonAttribute)
    else { print("no window to close"); exit(1) }
    let start = Date()
    AXUIElementPerformAction(b as! AXUIElement, kAXPressAction as CFString)
    watch(Press(app: a, window: w, frame: .zero))
    while !a.isTerminated, Date().timeIntervalSince(start) < 3 { RunLoop.main.run(until: Date() + 0.02) }
    print(a.isTerminated ? String(format: "quit after %.2f s", Date().timeIntervalSince(start)) : "still running")
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
log("started, accessibility: \(AXIsProcessTrustedWithOptions(prompt))")
var pressed: Press?
let down = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { e in
    pressed = e.cgEvent.flatMap { closeButton(at: $0.location) }
}
let up = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseUp) { e in
    defer { pressed = nil }
    if let p = pressed, let l = e.cgEvent?.location, p.frame.contains(l) { watch(p) }
}
app.run()
