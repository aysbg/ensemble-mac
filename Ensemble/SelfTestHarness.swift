import AppKit
import Foundation

/// In-process QA for shortcuts, menus, and buttons. Activated only by
/// `--self-test`. It posts real NSEvents through the app's own event queue, so
/// it exercises the local key monitor and menu actions without Accessibility
/// permission.
@MainActor
final class SelfTestHarness {
    static let shared = SelfTestHarness()
    /// True only during `--self-test`. AppDelegate uses it to let posted key
    /// events through even when the unattended host refuses app activation.
    private(set) static var isRunning = false
    private var started = false
    private var failures: [String] = []
    private var logLines: [String] = []
    private var axDumpPrinted = false

    func startIfRequested(model: AppModel) {
        guard !started, ProcessInfo.processInfo.arguments.contains("--self-test") else { return }
        started = true
        Self.isRunning = true
        if let report = ProcessInfo.processInfo.environment["ENSEMBLE_QA_REPORT"] {
            try? "".write(toFile: report, atomically: true, encoding: .utf8)
        }
        Task { @MainActor in
            await run(model: model)
        }
    }

    private func sleep(_ milliseconds: UInt64) async {
        try? await Task.sleep(nanoseconds: milliseconds * 1_000_000)
    }

    private func log(_ line: String) {
        logLines.append(line)
        print(line)
        fflush(stdout)
        if let report = ProcessInfo.processInfo.environment["ENSEMBLE_QA_REPORT"] {
            let url = URL(fileURLWithPath: report)
            let data = (line + "\n").data(using: .utf8) ?? Data()
            if let handle = try? FileHandle(forWritingTo: url) {
                handle.seekToEndOfFile()
                handle.write(data)
                try? handle.close()
            } else {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    private func check(_ name: String, _ condition: @autoclosure () -> Bool, _ detail: @autoclosure () -> String = "") {
        if condition() {
            log("SELFTEST PASS \(name)")
        } else {
            failures.append(name)
            log("SELFTEST FAIL \(name) \(detail())")
        }
        fflush(stdout)
    }

    private var mainWindow: NSWindow? {
        NSApp.windows.first(where: { $0.isVisible && $0.title == "Ensemble" })
    }

    private func bringToFront() {
        // Direct binary launches from a shell are not LaunchServices-activated.
        // Try the modern activation APIs before the legacy fallback.
        NSApp.unhide(nil)
        NSApp.activate()
        _ = NSRunningApplication.current.activate(options: [.activateAllWindows])
        NSApp.activate(ignoringOtherApps: true)
        if let window = mainWindow {
            window.makeKeyAndOrderFront(nil)
            window.makeMain()
        }
    }

    /// QA-only: direct binary launches and background sessions may not be
    /// allowed to self-activate with NSApp.activate. AppleEvents `activate`
    /// works without Accessibility permission. No user files are touched.
    private func ensureActive() async {
        // QA tries to bring the window forward, but must not depend on the
        // host yielding focus; AppDelegate's self-test mode handles that.
        bringToFront()
        await sleep(45)
    }

    private func postKey(_ characters: String, _ keyCode: UInt16) async {
        await ensureActive()
        guard let window = mainWindow else { return }
        let event = NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber,
            context: nil,
            characters: characters,
            charactersIgnoringModifiers: characters,
            isARepeat: false,
            keyCode: keyCode
        )
        let up = NSEvent.keyEvent(
            with: .keyUp,
            location: .zero,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime + 0.02,
            windowNumber: window.windowNumber,
            context: nil,
            characters: characters,
            charactersIgnoringModifiers: characters,
            isARepeat: false,
            keyCode: keyCode
        )
        if let event {
            NSApp.postEvent(event, atStart: true)
        }
        if let up {
            NSApp.postEvent(up, atStart: false)
        }
        await sleep(280)
        log("SELFTEST KEY '\(characters == " " ? "space" : characters)' keyWindow=\(NSApp.keyWindow?.title ?? "nil") main=\(NSApp.keyWindow?.isMainWindow ?? false) key=\(NSApp.keyWindow?.isKeyWindow ?? false) active=\(NSApp.isActive)")
        fflush(stdout)
    }

    private func run(model: AppModel) async {
        await ensureActive()
        await sleep(1100) // window, voices, note service start
        await ensureActive()

        for (index, window) in NSApp.windows.enumerated() {
            log("SELFTEST WINDOW \(index) title=\(window.title) class=\(type(of: window)) frame=\(NSStringFromRect(window.frame)) visible=\(window.isVisible) key=\(window.isKeyWindow) main=\(window.isMainWindow) level=\(window.level.rawValue)")
        }
        log("SELFTEST BEGIN voices=\(model.voices.count) mood=\(model.mood.rawValue) playing=\(model.isPlaying) audioError=\(model.audioError ?? "nil")")
        fflush(stdout)

        await ensureActive()
        await sleep(160)
        if NSApp.isActive {
            check("main window is key", NSApp.keyWindow?.isMainWindow == true, "key=\(String(describing: NSApp.keyWindow?.title))")
        } else {
            log("SELFTEST INFO host did not yield activation; posted events use self-test mode")
        }
        check("audio initially running", model.isPlaying && model.audioError == nil, "audioError=\(model.audioError ?? "nil")")

        // MARK: Single-key shortcuts (through AppDelegate local monitor)

        await postKey(" ", 49)
        check("space pauses", model.isPlaying == false)
        await postKey(" ", 49)
        check("space resumes", model.isPlaying == true)

        if !model.voices.isEmpty {
            await postKey("h", 4)
            check("H holds", model.isHeld == true)
            await postKey("h", 4)
            check("H releases", model.isHeld == false)

            let first = model.voices.first(where: { $0.appName.contains("StageWindow") }) ?? model.voices[0]
            model.selectVoice(first.id)
            await sleep(120)
            await postKey("s", 1)
            check("S solos selected voice", model.soloedVoiceID == first.id)
            await postKey("s", 1)
            check("S releases solo", model.soloedVoiceID == nil)
            await postKey("\u{1b}", 53)
            check("Escape clears selection", model.selectedVoiceID == nil)
        } else {
            log("SELFTEST SKIP hold/solo keys (no external windows)")
        }

        await postKey("2", 19)
        check("2 selects Dusk", model.mood == .dusk, "mood=\(model.mood.rawValue)")
        await postKey("3", 20)
        check("3 selects Deep", model.mood == .deep, "mood=\(model.mood.rawValue)")
        await postKey("4", 21)
        check("4 selects Playful", model.mood == .playful, "mood=\(model.mood.rawValue)")
        await postKey("1", 18)
        check("1 selects Sunroom", model.mood == .sunroom, "mood=\(model.mood.rawValue)")

        // MARK: Main menu commands

        guard let scoreMenu = NSApp.mainMenu?.item(withTitle: "Score")?.submenu else {
            check("Score menu exists", false, "menu titles=\(NSApp.mainMenu?.items.map(\.title) ?? [])")
            await finish(model: model)
            return
        }
        check("Score menu exists", true)
        log("SELFTEST MENU items: \(scoreMenu.items.map(\.title).joined(separator: " | "))")

        func menuItem(_ title: String) -> NSMenuItem? {
            scoreMenu.items.first { $0.title == title }
        }

        func invoke(_ item: NSMenuItem) async {
            if let action = item.action {
                NSApp.sendAction(action, to: item.target, from: item)
            }
            await sleep(260)
        }

        if let live = menuItem("Play/Pause Live Score") {
            let before = model.isPlaying
            await invoke(live)
            check("menu Play/Pause toggles", model.isPlaying != before, "before=\(before) after=\(model.isPlaying)")
            if model.isPlaying == false {
                await invoke(live)
                check("menu Play/Pause toggles back", model.isPlaying == true)
            }
        } else {
            check("menu item Play/Pause Live Score exists", false, "items=\(scoreMenu.items.map(\.title))")
        }

        if !model.voices.isEmpty {
            if let hold = menuItem("Hold or Release Chord") {
                await invoke(hold)
                check("menu Hold holds", model.isHeld == true)
                await invoke(hold)
                check("menu Hold releases", model.isHeld == false)
            } else {
                check("menu item Hold or Release Chord exists", false, "items=\(scoreMenu.items.map(\.title))")
            }

            let first = model.voices.first(where: { $0.appName.contains("StageWindow") }) ?? model.voices[0]
            model.selectVoice(first.id)
            await sleep(280)
            if let solo = menuItem("Solo Selected Voice") {
                await invoke(solo)
                check("menu Solo solos", model.soloedVoiceID == first.id)
                if let clear = menuItem("Clear Solo and Selection") {
                    await invoke(clear)
                    check("menu Clear clears", model.soloedVoiceID == nil && model.selectedVoiceID == nil)
                } else {
                    check("menu item Clear Solo and Selection exists", false)
                }
            } else {
                check("menu item Solo Selected Voice exists", false)
            }
        }

        if let moodMenu = NSApp.mainMenu?.item(withTitle: "Mood")?.submenu {
            log("SELFTEST MENU mood: \(moodMenu.items.map(\.title).joined(separator: " | "))")
            if let dusk = moodMenu.items.first(where: { $0.title == "Dusk" }) {
                await invoke(dusk)
                check("menu Dusk mood", model.mood == .dusk, "mood=\(model.mood.rawValue)")
            } else {
                check("menu item Dusk exists", false)
            }
            if let next = moodMenu.items.first(where: { $0.title == "Next Mood" }) {
                await invoke(next)
                check("menu Next Mood", model.mood == .deep, "mood=\(model.mood.rawValue)")
            } else {
                check("menu item Next Mood exists", false)
            }
            if let previous = moodMenu.items.first(where: { $0.title == "Previous Mood" }) {
                await invoke(previous)
                check("menu Previous Mood", model.mood == .dusk, "mood=\(model.mood.rawValue)")
            } else {
                check("menu item Previous Mood exists", false)
            }
            if let sunroom = moodMenu.items.first(where: { $0.title == "Sunroom" }) {
                await invoke(sunroom)
                check("menu Sunroom mood", model.mood == .sunroom, "mood=\(model.mood.rawValue)")
            }
        } else {
            check("Mood menu exists", false, "tops=\(NSApp.mainMenu?.items.map(\.title) ?? [])")
        }

        // MARK: Accessibility tree / actual button press

        await ensureActive()
        let accessibilityAvailable = NSApp.isActive
        if accessibilityAvailable {
            await pressAccessibleButton(identifier: "toggle-playback", model: model, expect: { model.isPlaying == false })
            await pressAccessibleButton(identifier: "toggle-playback", model: model, expect: { model.isPlaying == true })
            await pressAccessibleButton(identifier: "mood-dusk", model: model, expect: { model.mood == .dusk })
            await pressAccessibleButton(identifier: "mood-sunroom", model: model, expect: { model.mood == .sunroom })
            if !model.voices.isEmpty {
                // Prefer the helper process's windows: they are stable while the
                // user's own windows can come and go during this unattended test.
                if let stable = model.voices.first(where: { $0.appName.contains("StageWindow") }) ?? model.voices.first {
                    let stableID = stable.id
                    await pressAccessibleButton(identifier: "voice-\(stableID)", model: model, expect: { model.selectedVoiceID == stableID })
                    await pressAccessibleButton(identifier: "toggle-solo", model: model, expect: { model.soloedVoiceID == stableID })
                    await pressAccessibleButton(identifier: "clear-voice", model: model, expect: { model.selectedVoiceID == nil && model.soloedVoiceID == nil })
                }
            }
        } else {
            log("SELFTEST SKIP main-window AX button checks (unattended host did not yield activation)")
        }

        await mouseClickPlaybackButton(model: model)
        await testMenuBarExtra(model: model)

        await finish(model: model)
    }

    private func finish(model: AppModel) async {
        let summary = failures.isEmpty ? "PASS" : "FAIL(\(failures.count)): \(failures.joined(separator: ", "))"
        log("SELFTEST RESULT \(summary) voices=\(model.voices.count) playing=\(model.isPlaying) mood=\(model.mood.rawValue) audioError=\(model.audioError ?? "nil")")
        fflush(stdout)
        if let report = ProcessInfo.processInfo.environment["ENSEMBLE_QA_REPORT"] {
            try? logLines.joined(separator: "\n").write(toFile: report, atomically: true, encoding: .utf8)
        }
        model.shutdown()
        exit(failures.isEmpty ? 0 : 1)
    }

    // MARK: Accessibility

    private func axProtocol(_ object: Any) -> (any NSAccessibilityProtocol)? {
        object as? any NSAccessibilityProtocol
    }

    private func axPerform(_ object: Any, _ selector: String) -> Any? {
        guard let obj = object as? NSObject, obj.responds(to: Selector(selector)) else { return nil }
        return obj.perform(Selector(selector))?.takeUnretainedValue()
    }

    private func axChildren(of object: Any) -> [Any] {
        if let protocolObject = axProtocol(object) {
            return protocolObject.accessibilityChildren() ?? []
        }
        return axPerform(object, "accessibilityChildren") as? [Any] ?? []
    }

    private func axRole(_ object: Any) -> String {
        if let protocolObject = axProtocol(object) {
            return protocolObject.accessibilityRole()?.rawValue ?? ""
        }
        return axPerform(object, "accessibilityRole") as? String ?? ""
    }

    private func axLabel(_ object: Any) -> String {
        if let protocolObject = axProtocol(object) {
            return protocolObject.accessibilityLabel() ?? ""
        }
        return axPerform(object, "accessibilityLabel") as? String ?? ""
    }

    private func axIdentifier(_ object: Any) -> String {
        if let protocolObject = axProtocol(object) {
            return protocolObject.accessibilityIdentifier() ?? ""
        }
        return axPerform(object, "accessibilityIdentifier") as? String ?? ""
    }

    private func findAX(_ root: Any, label: String, depth: Int = 0) -> Any? {
        guard depth < 18 else { return nil }
        if axLabel(root) == label || axIdentifier(root) == label { return root }
        for child in axChildren(of: root) {
            if let found = findAX(child, label: label, depth: depth + 1) { return found }
        }
        return nil
    }

    /// Window accessibility children can be empty while the app is inactive.
    /// SwiftUI's hosting view still exposes its AccessibilityNode children, so
    /// search the content view as a fallback.
    private func findAXIn(_ root: Any, label: String) -> Any? {
        if let found = findAX(root, label: label) { return found }
        if let window = root as? NSWindow, let content = window.contentView, let found = findAX(content, label: label) {
            return found
        }
        return nil
    }

    private func dumpViews(_ view: NSView, depth: Int, budget: inout Int) {
        guard budget > 0, depth < 8 else { return }
        budget -= 1
        let axCount = axChildren(of: view).count
        log("SELFTEST VIEW \(String(repeating: "  ", count: depth))\(type(of: view)) frame=\(NSStringFromRect(view.frame)) axRole=\(axRole(view)) axLabel=\(axLabel(view)) axChildren=\(axCount)")
        for sub in view.subviews {
            dumpViews(sub, depth: depth + 1, budget: &budget)
        }
    }

    private func dumpAX(_ root: Any, depth: Int = 0, budget: inout Int) {
        guard budget > 0, depth < 9 else { return }
        budget -= 1
        let role = axRole(root)
        let label = axLabel(root)
        let identifier = axIdentifier(root)
        if ProcessInfo.processInfo.environment["SELFTEST_DUMP_DETAIL"] == "1", role == "AXStaticText" || role == "AXButton" || role == "AXHeading" {
            let value = axPerform(root, "accessibilityValue")
            let title = axPerform(root, "accessibilityTitle")
            let desc = axPerform(root, "accessibilityRoleDescription")
            log("SELFTEST AXDETAIL role=\(role) label=[\(label)] value=[\(String(describing: value))] title=[\(String(describing: title))] roleDesc=[\(String(describing: desc))] id=[\(identifier)]")
        }
        if !role.isEmpty || !label.isEmpty || !identifier.isEmpty {
            log("SELFTEST AX \(String(repeating: "  ", count: depth))role=\(role) label=\(label) id=\(identifier)")
        }
        for child in axChildren(of: root) {
            dumpAX(child, depth: depth + 1, budget: &budget)
        }
    }

    private func pressAccessibleButton(
        identifier: String,
        model: AppModel,
        expect: (() -> Bool)? = nil
    ) async {
        await ensureActive()
        guard let window = mainWindow else {
            check("AX '\(identifier)'", false, "no window")
            return
        }
        if !axDumpPrinted, ProcessInfo.processInfo.environment["SELFTEST_DUMP_AX"] == "1" {
            axDumpPrinted = true
            var budget = 300
            dumpAX(window, budget: &budget)
        }
        guard let element = findAXIn(window, label: identifier) else {
            check("AX button '\(identifier)' found", false)
            return
        }
        log("SELFTEST AX found '\(identifier)' role=\(axRole(element)) label=\(axLabel(element))")
        let pressed = axPress(element)
        await sleep(350)
        if let expect {
            check("AX press '\(identifier)'", expect(), "pressed=\(pressed) label=\(axLabel(element))")
        } else {
            check("AX press '\(identifier)'", pressed)
        }
    }

    private func captureMenuBarSnapshot(_ panel: NSWindow) {
        guard let path = ProcessInfo.processInfo.environment["SELFTEST_MENUBAR_SNAPSHOT"], !path.isEmpty else { return }
        guard let view = panel.contentView else { return }
        view.layoutSubtreeIfNeeded()
        view.displayIfNeeded()
        let bounds = view.bounds
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else { return }
        view.cacheDisplay(in: bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else { return }
        try? data.write(to: URL(fileURLWithPath: path), options: .atomic)
        log("SELFTEST MENUBAR snapshot wrote \(path) pixels=\(rep.pixelsWide)x\(rep.pixelsHigh)")
    }

    private func findPlayFocusRing(in view: NSView) -> NSView? {
        let name = String(describing: type(of: view))
        if name.contains("FocusRingView"), view.bounds.width >= 50, view.bounds.width <= 54, view.bounds.height >= 50, view.bounds.height <= 54, view.frame.minX < 80 {
            return view
        }
        for sub in view.subviews {
            if let found = findPlayFocusRing(in: sub) { return found }
        }
        return nil
    }

    private func mouseClickPlaybackButton(model: AppModel) async {
        await ensureActive()
        guard let window = mainWindow, let content = window.contentView, let ring = findPlayFocusRing(in: content) else {
            check("mouse click play button found", false, "focus ring view not found")
            return
        }
        let centerInWindow = ring.convert(CGPoint(x: ring.bounds.midX, y: ring.bounds.midY), to: nil)
        log("SELFTEST MOUSE click target centerInWindow=\(centerInWindow) ringFrame=\(NSStringFromRect(ring.frame)) flipped=\(ring.isFlipped)")
        let click = { (type: NSEvent.EventType, eventNumber: Int) -> NSEvent? in
            NSEvent.mouseEvent(
                with: type,
                location: centerInWindow,
                modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber,
                context: nil,
                eventNumber: eventNumber,
                clickCount: 1,
                pressure: 1
            )
        }
        if let down = click(.leftMouseDown, 10), let up = click(.leftMouseUp, 11) {
            NSApp.postEvent(down, atStart: true)
            NSApp.postEvent(up, atStart: false)
        }
        await sleep(380)
        check("mouse click pauses", model.isPlaying == false, "playing=\(model.isPlaying)")
        if let down = click(.leftMouseDown, 12), let up = click(.leftMouseUp, 13) {
            NSApp.postEvent(down, atStart: true)
            NSApp.postEvent(up, atStart: false)
        }
        await sleep(380)
        check("mouse click resumes", model.isPlaying == true, "playing=\(model.isPlaying)")
    }

    private func findStatusBarButton(in view: NSView) -> NSStatusBarButton? {
        if let button = view as? NSStatusBarButton { return button }
        for sub in view.subviews {
            if let found = findStatusBarButton(in: sub) { return found }
        }
        return nil
    }

    private func testMenuBarExtra(model: AppModel) async {
        await ensureActive()
        guard let main = mainWindow else {
            check("menu bar: main window available", false)
            return
        }
        let statusWindows = NSApp.windows.filter { String(describing: type(of: $0)).contains("NSStatusBarWindow") }
        let statusWindow = statusWindows.first(where: { $0.frame.width >= 24 && $0.frame.origin.y > 500 })
        guard let statusWindow, let content = statusWindow.contentView, let button = findStatusBarButton(in: content) else {
            check("menu bar: status item button found", false, "statusWindows=\(statusWindows.map { "\($0.title) \(NSStringFromRect($0.frame))" })")
            return
        }
        check("menu bar: status item button found", true)

        log("SELFTEST MENUBAR status window title=\(statusWindow.title) frame=\(NSStringFromRect(statusWindow.frame)) windowNumber=\(statusWindow.windowNumber) button=\(type(of: button)) target=\(String(describing: button.target)) action=\(String(describing: button.action))")
        button.performClick(nil)
        await sleep(650)

        func visiblePanels() -> [NSWindow] {
            NSApp.windows.filter {
                $0.isVisible && $0 !== main && $0 !== statusWindow && $0.frame.height > 120 && $0.frame.width > 180
            }
        }
        var panels = visiblePanels()
        if panels.isEmpty {
            // Some MenuBarExtra implementations track mouse events rather than
            // the button's action. Click the real status item window.
            let point = CGPoint(x: statusWindow.frame.width / 2, y: statusWindow.frame.height / 2)
            let down = NSEvent.mouseEvent(with: .leftMouseDown, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: statusWindow.windowNumber, context: nil, eventNumber: 21, clickCount: 1, pressure: 1)
            let up = NSEvent.mouseEvent(with: .leftMouseUp, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime + 0.03, windowNumber: statusWindow.windowNumber, context: nil, eventNumber: 22, clickCount: 1, pressure: 1)
            if let down { NSApp.postEvent(down, atStart: true) }
            if let up { NSApp.postEvent(up, atStart: false) }
            await sleep(750)
            panels = visiblePanels()
        }
        log("SELFTEST MENUBAR visible panels: \(panels.map { "\(type(of: $0)) \($0.title) \(NSStringFromRect($0.frame))" })")
        guard let panel = panels.first else {
            check("menu bar: panel opened", false, "statusWindows=\(statusWindows.count) windows=\(NSApp.windows.map { "\(type(of: $0)) visible=\($0.isVisible) \(NSStringFromRect($0.frame))" })")
            return
        }
        check("menu bar: panel opened", true)
        captureMenuBarSnapshot(panel)

        guard NSApp.isActive else {
            log("SELFTEST SKIP menu bar button checks (unattended host did not yield activation)")
            button.performClick(nil)
            await sleep(200)
            return
        }

        if let play = findAXIn(panel, label: "mb-toggle-playback") {
            let before = model.isPlaying
            _ = axPress(play)
            await sleep(320)
            check("menu bar: play/pause button", model.isPlaying != before, "before=\(before) after=\(model.isPlaying)")
            if !model.isPlaying {
                _ = axPress(play)
                await sleep(300)
                check("menu bar: play/pause restores", model.isPlaying == true)
            }
        } else {
            check("menu bar: play/pause button found", false)
        }

        if !model.voices.isEmpty {
            if let hold = findAXIn(panel, label: "mb-toggle-hold") {
                _ = axPress(hold)
                await sleep(300)
                check("menu bar: hold button", model.isHeld == true)
                _ = axPress(hold)
                await sleep(300)
                check("menu bar: hold button releases", model.isHeld == false)
            } else {
                check("menu bar: hold button found", false)
            }
        }

        if let dusk = findAXIn(panel, label: "mb-mood-dusk") {
            _ = axPress(dusk)
            await sleep(350)
            check("menu bar: Dusk mood", model.mood == .dusk, "mood=\(model.mood.rawValue)")
        } else {
            check("menu bar: Dusk mood button found", false)
        }
        if let sunroom = findAXIn(panel, label: "mb-mood-sunroom") {
            _ = axPress(sunroom)
            await sleep(350)
            check("menu bar: Sunroom mood", model.mood == .sunroom, "mood=\(model.mood.rawValue)")
        } else {
            check("menu bar: Sunroom mood button found", false)
        }

        // Clicking the status item again closes the panel.
        button.performClick(nil)
        await sleep(250)

        // Close the main window, then reopen it from the status item panel.
        main.performClose(nil)
        await sleep(450)
        check("main window closes", main.isVisible == false, "visible=\(main.isVisible)")
        log("SELFTEST MENUBAR windows after close: \(NSApp.windows.filter(\.isVisible).map { "\(type(of: $0)) \($0.title) \(NSStringFromRect($0.frame))" })")

        button.performClick(nil)
        await sleep(650)
        let reopenPanels = NSApp.windows.filter {
            $0.isVisible && $0.frame.height > 120 && $0.frame.width > 180 && !($0.title == "Ensemble" && !($0 is NSPanel))
        }
        if let reopenPanel = reopenPanels.first, let open = findAXIn(reopenPanel, label: "mb-open") {
            _ = axPress(open)
            await sleep(800)
            let visibleMain = NSApp.windows.first(where: { $0.title == "Ensemble" && !($0 is NSPanel) && $0.isVisible })
            check("menu bar Open Ensemble reopens main window", visibleMain != nil, "windows=\(NSApp.windows.filter(\.isVisible).map { "\(type(of: $0)) \($0.title) \(NSStringFromRect($0.frame))" })")
        } else {
            check("menu bar reopen panel opened", false, "visible=\(NSApp.windows.filter(\.isVisible).map { "\(type(of: $0)) \($0.title)" })")
        }
    }

    private func axPress(_ element: Any) -> Bool {
        if let protocolObject = axProtocol(element) {
            return protocolObject.accessibilityPerformPress()
        }
        guard let obj = element as? NSObject else { return false }
        let selector = NSSelectorFromString("accessibilityPerformPress")
        guard obj.responds(to: selector) else { return false }
        // SwiftUI.AccessibilityNode implements the Objective-C action but does
        // not conform to NSAccessibilityProtocol. A BOOL YES is a non-nil
        // result value for perform(); we only test for nil, never dereference.
        return obj.perform(selector) != nil
    }
}
