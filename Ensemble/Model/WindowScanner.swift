import AppKit
import CoreGraphics
import Foundation

// MARK: - Desktop geometry

/// The union of all active displays in Core Graphics coordinates
/// (origin top-left of the main display, y grows downward).
struct DesktopGeometry: Equatable, Sendable {
    let unionRect: CGRect

    static let fallback = DesktopGeometry(
        unionRect: CGRect(x: 0, y: 0, width: 1440, height: 900)
    )

    static func current() -> DesktopGeometry {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else {
            return fallback
        }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &ids, &count) == .success else {
            return fallback
        }
        var union = CGRect.null
        for id in ids.prefix(Int(count)) {
            union = union.union(CGDisplayBounds(id))
        }
        guard !union.isNull, union.width > 10, union.height > 10 else { return fallback }
        return DesktopGeometry(unionRect: union)
    }

    /// Normalized center of a window frame. x: left→right 0…1, y: top→bottom 0…1.
    func normalizedPoint(for frame: CGRect) -> CGPoint {
        let rect = unionRect
        guard rect.width > 0, rect.height > 0 else { return CGPoint(x: 0.5, y: 0.5) }
        let centerX = frame.midX
        let centerY = frame.midY
        let nx = (centerX - rect.minX) / rect.width
        let ny = (centerY - rect.minY) / rect.height
        return CGPoint(x: min(max(nx, 0), 1), y: min(max(ny, 0), 1))
    }

    func normalizedArea(for frame: CGRect) -> Double {
        let rect = unionRect
        let total = Double(rect.width * rect.height)
        guard total > 0 else { return 0 }
        let area = Double(max(0, frame.width) * max(0, frame.height))
        return min(max(area / total, 0), 1)
    }

    func normalizedWidth(for frame: CGRect) -> Double {
        guard unionRect.width > 0 else { return 0 }
        return min(max(Double(frame.width / unionRect.width), 0), 1)
    }
}

// MARK: - Window info

struct WindowInfo: Equatable, Sendable {
    let id: UInt32
    let ownerName: String
    let appName: String
    let bundleIdentifier: String?
    let pid: pid_t
    let frame: CGRect
    let layer: Int
}

// MARK: - Scanner

struct WindowScanner {
    /// System UI processes that expose layer-0 windows but are not user documents.
    static let excludedBundleIDs: Set<String> = [
        "com.apple.dock",
        "com.apple.controlcenter",
        "com.apple.notificationcenterui",
        "com.apple.systemuiserver",
        "com.apple.Spotlight",
        "com.apple.loginwindow",
        "com.apple.WindowManager",
        "com.apple.wallpaper.agent",
        "com.apple.wallpaper",
        "com.apple.ScreenCaptureUI",
        "com.apple.SecurityAgent",
        "com.apple.UserNotificationCenter",
        "com.apple.TextInputMenuAgent",
        "com.apple.TextInputSwitcher",
        "com.apple.quicklook.QuickLookUIService",
        "com.apple.appkit.xpc.openAndSavePanelService",
        "com.apple.CoreServicesUIAgent"
    ]

    static let excludedOwnerNames: Set<String> = [
        "Window Server",
        "Dock",
        "Control Center",
        "Notification Center",
        "Spotlight",
        "SystemUIServer",
        "loginwindow",
        "universalAccessAuthWarn",
        "WindowManager",
        "Wallpaper",
        "ScreenCaptureUI",
        "TextInputMenuAgent",
        "QuickLookUIService",
        "Open and Save Panel Service",
        "LookupViewService",
        "CharacterPalette"
    ]

    static let minimumWindowSize = CGSize(width: 120, height: 80)
    static let maximumVoices = 8

    /// Public, permission-free scan. Returns candidate windows that are on screen,
    /// layer 0, large enough to be a real window, and not system chrome.
    func scan(geometry: DesktopGeometry = .current()) -> [WindowInfo] {
        // QA hook only: lets the empty state be captured on a machine that
        // already has other apps open. Normal launches never set this.
        if ProcessInfo.processInfo.environment["ENSEMBLE_FORCE_EMPTY"] == "1" {
            return []
        }
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
        return Self.windows(from: list, geometry: geometry, excludingPID: ProcessInfo.processInfo.processIdentifier)
    }

    /// Pure parsing step, separated so tests can feed synthetic WindowServer dictionaries.
    static func windows(
        from list: [[String: Any]],
        geometry: DesktopGeometry,
        excludingPID: pid_t
    ) -> [WindowInfo] {
        var result: [WindowInfo] = []
        var seen = Set<UInt32>()

        for entry in list {
            let layer = entry[kCGWindowLayer as String] as? Int ?? -1
            guard layer == 0 else { continue }

            let alpha = entry[kCGWindowAlpha as String] as? Double ?? 1
            guard alpha > 0.35 else { continue }

            let pid = entry[kCGWindowOwnerPID as String] as? Int32 ?? 0
            guard pid > 0, pid != excludingPID else { continue }

            let owner = entry[kCGWindowOwnerName as String] as? String ?? ""
            guard !owner.isEmpty, !excludedOwnerNames.contains(owner) else { continue }

            guard let number = entry[kCGWindowNumber as String] as? UInt32 ?? (entry[kCGWindowNumber as String] as? Int).map({ UInt32($0) }) else {
                continue
            }
            guard !seen.contains(number) else { continue }

            guard let boundsDict = entry[kCGWindowBounds as String] as? [String: Any],
                  let frame = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else {
                continue
            }
            guard frame.width >= minimumWindowSize.width,
                  frame.height >= minimumWindowSize.height,
                  frame.intersects(geometry.unionRect) else {
                continue
            }

            let running = NSRunningApplication(processIdentifier: pid)
            if let bundleID = running?.bundleIdentifier {
                if excludedBundleIDs.contains(bundleID) { continue }
                // Background agents and system UI have no user-facing windows.
                if running?.activationPolicy == .prohibited { continue }
            }
            let appName = running?.localizedName ?? owner
            guard !excludedOwnerNames.contains(appName) else { continue }

            let info = WindowInfo(
                id: number,
                ownerName: owner,
                appName: appName,
                bundleIdentifier: running?.bundleIdentifier,
                pid: pid,
                frame: frame,
                layer: layer
            )
            seen.insert(number)
            result.append(info)
        }

        // Choose the largest windows: tiny palettes should not crowd out real work.
        result.sort { lhs, rhs in
            let la = lhs.frame.width * lhs.frame.height
            let ra = rhs.frame.width * rhs.frame.height
            if la != ra { return la > ra }
            return lhs.id < rhs.id
        }
        return Array(result.prefix(maximumVoices))
    }
}
