import Cocoa
import CoreGraphics

let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] ?? []
var count = 0
for w in list {
    let layer = w[kCGWindowLayer as String] as? Int ?? -1
    guard layer == 0 else { continue }
    let owner = w[kCGWindowOwnerName as String] as? String ?? "?"
    let name = w[kCGWindowName as String] as? String ?? ""
    let bounds = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
    let alpha = w[kCGWindowAlpha as String] as? Double ?? 1
    let pid = w[kCGWindowOwnerPID as String] as? Int32 ?? 0
    print("owner=\(owner) name=\(name) pid=\(pid) alpha=\(alpha) bounds=\(bounds)")
    count += 1
    if count >= 12 { break }
}
print("total layer0=\(list.filter { ($0[kCGWindowLayer as String] as? Int ?? -1) == 0 }.count)")
