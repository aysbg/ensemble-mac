import AppKit
import SwiftUI

@main
struct EnsembleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("Ensemble", id: "main") {
            MainView()
                .environment(appDelegate.model)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1180, height: 760)
        .commands {
            EnsembleCommands(model: appDelegate.model)
        }
    }
}

// MARK: - App delegate

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel()
    private var keyMonitor: Any?
    private var statusItem: NSStatusItem?
    private var statusPopover: NSPopover?
    private var statusButton: NSStatusBarButton?
    private var forcedAppearance: NSAppearance?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureAppearance()
        NSApp.setActivationPolicy(.regular)
        model.start()
        setupStatusItem()
        if !DebugHarness.isSnapshotRun {
            installKeyMonitor()
        }
        DebugHarness.shared.startIfRequested(model: model)
        SelfTestHarness.shared.startIfRequested(model: model)
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        statusPopover?.performClose(nil)
        if let statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
            self.statusItem = nil
        }
        model.shutdown()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        model.refreshNow()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            showMainWindow()
        }
        return true
    }

    // MARK: Status item

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = Self.makeStatusIcon()
            button.imagePosition = .imageOnly
            button.toolTip = "Ensemble — open the live score"
            button.target = self
            button.action = #selector(togglePopover(_:))
            button.sendAction(on: [.leftMouseUp])
            button.setAccessibilityLabel("Ensemble menu bar panel")
            statusButton = button
        }

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        let root = MenuBarView(
            onOpen: { [weak self] in self?.openMainFromStatusItem() },
            onQuit: { NSApp.terminate(nil) }
        )
        .environment(model)
        let hosting = NSHostingController(rootView: root)
        if let forcedAppearance {
            // NSPopover windows do not inherit the NSApp appearance override
            // used by the QA screenshot mode.
            hosting.view.appearance = forcedAppearance
        }
        popover.contentViewController = hosting
        popover.contentSize = NSSize(width: 304, height: 336)
        statusPopover = popover
        statusItem = item
    }

    private static func makeStatusIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()
            let pane = NSBezierPath(roundedRect: NSRect(x: 2.2, y: 3.4, width: 13.6, height: 11.2), xRadius: 2.6, yRadius: 2.6)
            pane.lineWidth = 1.35
            pane.stroke()

            let split = NSBezierPath()
            split.move(to: NSPoint(x: 8.1, y: 3.4))
            split.line(to: NSPoint(x: 8.1, y: 14.6))
            split.lineWidth = 1.15
            split.stroke()

            // Three tiny sound bars in the right pane.
            let heights: [CGFloat] = [3.2, 5.6, 4.2]
            for (index, height) in heights.enumerated() {
                let x = 9.6 + CGFloat(index) * 1.85
                let bar = NSBezierPath(roundedRect: NSRect(x: x, y: 9.0 - height / 2, width: 1.35, height: height), xRadius: 0.65, yRadius: 0.65)
                bar.fill()
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Ensemble"
        return image
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let popover = statusPopover, let button = statusButton else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func openMainFromStatusItem() {
        statusPopover?.performClose(nil)
        showMainWindow()
    }

    private func showMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApp.windows.first(where: { $0.title == "Ensemble" && !($0 is NSPanel) }) {
            window.isReleasedWhenClosed = false
            window.makeKeyAndOrderFront(nil)
        } else {
            model.openMainWindowAction?()
        }
    }

    // MARK: Appearance override for screenshots

    private func configureAppearance() {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "--appearance"), index + 1 < args.count else { return }
        switch args[index + 1].lowercased() {
        case "dark":
            forcedAppearance = NSAppearance(named: .darkAqua)
        case "light":
            forcedAppearance = NSAppearance(named: .aqua)
        default:
            break
        }
        NSApp.appearance = forcedAppearance
    }

    // MARK: Single-key shortcuts

    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            guard let self, self.handleSingleKey(event) else { return event }
            return nil
        }
    }

    private func handleSingleKey(_ event: NSEvent) -> Bool {
        // Only when the main score window is key. Menu bar popover and panels
        // keep their normal keyboard behavior.
        let selfTest = SelfTestHarness.isRunning
        guard NSApp.keyWindow?.isMainWindow == true || selfTest else { return false }
        let blocked: NSEvent.ModifierFlags = [.command, .control, .option, .shift]
        guard event.modifierFlags.intersection(blocked).isEmpty else { return false }

        switch event.keyCode {
        case 49: // Space
            model.togglePlayback()
            return true
        case 53: // Escape
            model.clearSelection()
            return true
        default:
            break
        }

        switch event.charactersIgnoringModifiers?.lowercased() {
        case "h":
            model.toggleHold()
            return true
        case "s":
            model.toggleSolo()
            return true
        case "r":
            model.regenerateNote()
            return true
        case "1":
            model.setMood(.sunroom)
            return true
        case "2":
            model.setMood(.dusk)
            return true
        case "3":
            model.setMood(.deep)
            return true
        case "4":
            model.setMood(.playful)
            return true
        default:
            return false
        }
    }
}

// MARK: - Commands

struct EnsembleCommands: Commands {
    let model: AppModel

    // Menu titles and enabled states are intentionally static. SwiftUI does
    // not re-evaluate a Commands value when an @Observable model changes, so
    // state-dependent titles (e.g. Pause -> Play) would go stale after launch.
    // Actions are idempotent/toggle-safe; dynamic state lives in the window,
    // menu bar panel, and shortcuts.
    var body: some Commands {
        CommandMenu("Score") {
            Button("Play/Pause Live Score") {
                model.togglePlayback()
            }
            .keyboardShortcut("p", modifiers: [.command])

            Button("Hold or Release Chord") {
                model.toggleHold()
            }
            .keyboardShortcut("h", modifiers: [.command, .shift])

            Divider()

            Button("Solo Selected Voice") {
                model.toggleSolo()
            }
            .keyboardShortcut("s", modifiers: [.command, .shift])

            Button("Clear Solo and Selection") {
                model.clearSelection()
            }
            .keyboardShortcut("c", modifiers: [.command, .option])

            Divider()

            Button("Write a New Program Note") {
                model.regenerateNote()
            }
            .keyboardShortcut("r", modifiers: [.command])
        }

        CommandMenu("Mood") {
            Button("Sunroom") { model.setMood(.sunroom) }
            Button("Dusk") { model.setMood(.dusk) }
            Button("Deep") { model.setMood(.deep) }
            Button("Playful") { model.setMood(.playful) }

            Divider()

            Button("Next Mood") {
                model.setMood(stepMood(1))
            }
            .keyboardShortcut("]", modifiers: [.command])

            Button("Previous Mood") {
                model.setMood(stepMood(-1))
            }
            .keyboardShortcut("[", modifiers: [.command])
        }
    }

    private func stepMood(_ delta: Int) -> Mood {
        let moods = Mood.allCases
        let current = moods.firstIndex(of: model.mood) ?? 0
        let next = (current + delta + moods.count) % moods.count
        return moods[next]
    }
}

// MARK: - Window configuration

struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            Self.configure(view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            Self.configure(nsView.window)
        }
    }

    private static func configure(_ window: NSWindow?) {
        guard let window else { return }
        window.title = "Ensemble"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask.insert(.fullSizeContentView)
        window.isMovableByWindowBackground = true
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 900, height: 620)
        window.collectionBehavior.insert(.fullScreenPrimary)
    }
}
