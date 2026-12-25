import CoreGraphics
import Foundation
let list = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
var counts: [String: Int] = [:]
for w in list {
    let layer = w[kCGWindowLayer as String] as? Int ?? -1
    guard layer == 0 else { continue }
    let owner = w[kCGWindowOwnerName as String] as? String ?? "?"
    let onscreen = w[kCGWindowIsOnscreen as String] as? Bool
    let alpha = w[kCGWindowAlpha as String] as? Double ?? -1
    let b = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
    let ww = b["Width"] as? Double ?? 0, hh = b["Height"] as? Double ?? 0
    if ww < 120 || hh < 80 { continue }
    let key = "\(owner) onscreen=\(onscreen.map(String.init) ?? "nil") alpha=\(alpha)"
    counts[key, default: 0] += 1
    if counts[key, default: 0] <= 1 { print(key, "frame=\(ww)x\(hh)") }
}
print("total entries", list.count)
