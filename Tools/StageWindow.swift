import AppKit
import Foundation

/// QA helper: opens real external windows and can move/close one on a timer so
/// Ensemble's live mapping can be verified without Accessibility permission.
/// Not part of the app bundle.
final class StageDelegate: NSObject, NSApplicationDelegate {
    private var windows: [NSWindow] = []
    private var timers: [Timer] = []
    private var args: [String] = []
    private var mainHeight: CGFloat = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        args = ProcessInfo.processInfo.arguments
        NSApp.setActivationPolicy(.accessory)
        let screen = NSScreen.main?.frame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        mainHeight = screen.height

        let specs: [(CGFloat, CGFloat, CGFloat, CGFloat)]
        if let raw = value(after: "--frames") {
            specs = raw.split(separator: ";").compactMap { part in
                let n = part.split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
                guard n.count == 4 else { return nil }
                return (CGFloat(n[0]), CGFloat(n[1]), CGFloat(n[2]), CGFloat(n[3]))
            }
        } else {
            specs = [
                (140, 140, 500, 330),
                (840, 210, 500, 330),
                (500, 640, 520, 300)
            ]
        }

        let titles = ["Stage Window A", "Stage Window B", "Stage Window C", "Stage Window D", "Stage Window E"]
        let colors: [NSColor] = [
            NSColor(srgbRed: 0.11, green: 0.16, blue: 0.21, alpha: 1),
            NSColor(srgbRed: 0.13, green: 0.24, blue: 0.27, alpha: 1),
            NSColor(srgbRed: 0.26, green: 0.18, blue: 0.12, alpha: 1),
            NSColor(srgbRed: 0.17, green: 0.22, blue: 0.18, alpha: 1),
            NSColor(srgbRed: 0.22, green: 0.17, blue: 0.25, alpha: 1)
        ]

        for (index, spec) in specs.enumerated() {
            let topLeft = CGRect(x: spec.0, y: spec.1, width: spec.2, height: spec.3)
            let appKitFrame = CGRect(
                x: topLeft.minX,
                y: mainHeight - topLeft.minY - topLeft.height,
                width: topLeft.width,
                height: topLeft.height
            )
            let window = NSWindow(
                contentRect: appKitFrame,
                styleMask: [.titled, .closable, .resizable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            window.title = titles[index % titles.count]
            window.isReleasedWhenClosed = false
            window.level = .normal
            window.backgroundColor = colors[index % colors.count]
            window.hasShadow = true
            window.isMovableByWindowBackground = true

            let content = NSView(frame: CGRect(origin: .zero, size: appKitFrame.size))
            content.wantsLayer = true
            content.layer?.backgroundColor = colors[index % colors.count].cgColor
            let label = NSTextField(labelWithString: "STAGE \(index + 1)")
            label.font = NSFont(name: "NewYork-Medium", size: 34) ?? NSFont.systemFont(ofSize: 34, weight: .medium)
            label.textColor = NSColor(srgbRed: 0.95, green: 0.92, blue: 0.86, alpha: 0.9)
            label.frame = CGRect(x: 26, y: appKitFrame.height - 76, width: appKitFrame.width - 52, height: 44)
            label.autoresizingMask = [.width, .minYMargin]
            content.addSubview(label)
            window.contentView = content
            window.makeKeyAndOrderFront(nil)
            windows.append(window)
        }

        NSApp.activate(ignoringOtherApps: true)

        if let move = value(after: "--move") {
            let n = move.split(separator: ",").compactMap { Double($0) }
            if n.count >= 4, !windows.isEmpty {
                scheduleMove(index: 0, delay: n[0], dx: n[1], dy: n[2], duration: n[3])
            }
        }

        if let close = value(after: "--close") {
            let n = close.split(separator: ",").compactMap { Double($0) }
            if n.count >= 2 {
                let index = Int(n[1])
                if windows.indices.contains(index) {
                    let timer = Timer.scheduledTimer(withTimeInterval: n[0], repeats: false) { [weak self] _ in
                        self?.windows[index].orderOut(nil)
                        print("STAGE close \(index)")
                        fflush(stdout)
                    }
                    RunLoop.main.add(timer, forMode: .common)
                    timers.append(timer)
                }
            }
        }

        if let quit = value(after: "--auto-quit").flatMap(Double.init) {
            let timer = Timer.scheduledTimer(withTimeInterval: quit, repeats: false) { _ in
                NSApp.terminate(nil)
            }
            RunLoop.main.add(timer, forMode: .common)
            timers.append(timer)
        }

        print("STAGE opened \(windows.count) window(s) mainHeight=\(Int(mainHeight))")
        fflush(stdout)
    }

    private func scheduleMove(index: Int, delay: Double, dx: Double, dy: Double, duration: Double) {
        let window = windows[index]
        let startFrame = window.frame
        // dy is in top-left (down-positive) screen space. Moving "up" is negative dy.
        let start = Date()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            let elapsed = Date().timeIntervalSince(start) - delay
            if elapsed < 0 { return }
            let t = min(max(elapsed / max(duration, 0.05), 0), 1)
            let eased = t * t * (3 - 2 * t)
            let origin = CGPoint(
                x: startFrame.origin.x + CGFloat(dx * eased),
                y: startFrame.origin.y - CGFloat(dy * eased)
            )
            window.setFrameOrigin(origin)
            if t >= 1 {
                timer.invalidate()
                print("STAGE moved \(index) to frame=\(Int(window.frame.minX)),\(Int(self.mainHeight - window.frame.maxY)),\(Int(window.frame.width)),\(Int(window.frame.height))")
                fflush(stdout)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        timers.append(timer)
    }

    private func value(after flag: String) -> String? {
        guard let index = args.firstIndex(of: flag), index + 1 < args.count else { return nil }
        return args[index + 1]
    }
}

let app = NSApplication.shared
let delegate = StageDelegate()
app.delegate = delegate
app.run()
