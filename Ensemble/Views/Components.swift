import AppKit
import SwiftUI

// MARK: - Pane mark

/// The app's window-pane glyph, drawn rather than shipped as an image so it
/// stays crisp at any size.
struct PaneMark: View {
    let theme: EnsembleTheme
    var size: CGFloat = 32
    var accentIndex: Int = 0

    var body: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let inset: CGFloat = max(1.5, w * 0.055)
            let rect = CGRect(x: inset, y: inset, width: w - inset * 2, height: h - inset * 2)
            let path = Path(roundedRect: rect, cornerRadius: w * 0.15)
            context.stroke(path, with: .color(theme.ink), lineWidth: max(1.4, w * 0.05))

            let splitX = rect.minX + rect.width * 0.52
            let splitY = rect.minY + rect.height * 0.56
            var cross = Path()
            cross.move(to: CGPoint(x: splitX, y: rect.minY))
            cross.addLine(to: CGPoint(x: splitX, y: rect.maxY))
            cross.move(to: CGPoint(x: rect.minX, y: splitY))
            cross.addLine(to: CGPoint(x: rect.maxX, y: splitY))
            context.stroke(cross, with: .color(theme.ink), lineWidth: max(1.2, w * 0.04))

            let accent = theme.voiceColor(accentIndex)
            let paneInset = w * 0.14
            let paneRect = CGRect(
                x: rect.minX + paneInset,
                y: rect.minY + paneInset,
                width: splitX - rect.minX - paneInset * 1.4,
                height: splitY - rect.minY - paneInset * 1.4
            )
            if paneRect.width > 0, paneRect.height > 0 {
                let pane = Path(roundedRect: paneRect, cornerRadius: w * 0.055)
                context.fill(pane, with: .color(accent))
            }

            // Three small sound lines in the diagonally opposite pane.
            let lineX = splitX + (rect.maxX - splitX) * 0.28
            let lineWidth = (rect.maxX - splitX) * 0.42
            let lineColor = theme.ink.opacity(0.55)
            for (index, fraction) in [0.68, 0.46, 0.30].enumerated() {
                let y = splitY + (rect.maxY - splitY) * fraction
                var line = Path()
                line.move(to: CGPoint(x: lineX, y: y))
                line.addLine(to: CGPoint(x: lineX + lineWidth * (index == 1 ? 0.7 : 1.0), y: y))
                context.stroke(line, with: .color(lineColor), lineWidth: max(1, w * 0.035))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - Hairline

struct Hairline: View {
    let theme: EnsembleTheme
    var opacity: Double = 1

    var body: some View {
        Rectangle()
            .fill(theme.hairline.opacity(opacity))
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

// MARK: - App icon

@MainActor
final class AppIconCache {
    static let shared = AppIconCache()
    private var cache: [String: NSImage] = [:]

    func icon(forApp appName: String, bundleIdentifier: String?, pid: pid_t) -> NSImage? {
        let key = bundleIdentifier ?? appName
        if let cached = cache[key] { return cached }

        var image: NSImage?
        if let running = NSRunningApplication(processIdentifier: pid) {
            image = running.icon
        }
        if image == nil, let bundleIdentifier,
           let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            image = NSWorkspace.shared.icon(forFile: url.path)
        }
        if image == nil {
            image = NSImage(named: NSImage.applicationIconName)
        }
        if let image {
            cache[key] = image
        }
        return image
    }
}

struct AppIconView: View {
    let appName: String
    let bundleIdentifier: String?
    let pid: pid_t
    let color: Color
    var size: CGFloat = 26

    var body: some View {
        Group {
            if let image = AppIconCache.shared.icon(forApp: appName, bundleIdentifier: bundleIdentifier, pid: pid) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
            } else {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .fill(color)
                    .overlay {
                        Text(String(appName.prefix(1)).uppercased())
                            .font(.system(size: size * 0.46, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - Status badge

struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .tracking(1.0)
            .foregroundStyle(color)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(
                Capsule(style: .continuous).fill(color.opacity(0.08))
            )
            .overlay(
                Capsule(style: .continuous).stroke(color.opacity(0.45), lineWidth: 1)
            )
            .accessibilityLabel(text.capitalized)
    }
}

// MARK: - Piece title

struct PieceTitleView: View {
    let title: String
    let theme: EnsembleTheme
    var size: CGFloat = 36

    var body: some View {
        titleText
            .font(theme.serif(size, weight: .regular))
            .lineLimit(1)
            .minimumScaleFactor(0.62)
            .accessibilityLabel(title)
    }

    private var titleText: Text {
        let words = title.split(separator: " ").map(String.init)
        guard words.count > 1, let last = words.last else {
            return Text(title).foregroundColor(theme.ink)
        }
        let prefix = words.dropLast().joined(separator: " ")
        let head = Text(prefix + " ").foregroundColor(theme.ink)
        let tail = Text(last).foregroundColor(theme.accent).italic()
        return Text("\(head)\(tail)")
    }
}

// MARK: - Error banner

struct AudioErrorBanner: View {
    let message: String
    let theme: EnsembleTheme
    let retry: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(theme.accent)
            Text(message)
                .font(theme.ui(11.5, weight: .medium))
                .foregroundStyle(theme.ink)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Button(action: retry) {
                Text("Try again")
                    .font(theme.ui(11, weight: .semibold))
                    .foregroundStyle(theme.paper)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous).fill(theme.ink)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Try starting audio again")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(theme.accent.opacity(0.55), lineWidth: 1)
        )
        .shadow(color: theme.shadow, radius: 10, y: 4)
        .accessibilityElement(children: .contain)
    }
}
