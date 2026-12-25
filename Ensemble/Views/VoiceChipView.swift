import SwiftUI

struct VoiceChipView: View {
    let voice: Voice
    let isSelected: Bool
    let isSoloed: Bool
    let isDimmed: Bool
    let theme: EnsembleTheme
    let reduceMotion: Bool
    let onSelect: () -> Void

    @State private var hovering = false

    private var voiceColor: Color { theme.voiceColor(voice.colorIndex) }

    private var panShort: String {
        let percent = Int((abs(voice.pan) * 100).rounded())
        if percent <= 1 { return "centre" }
        return voice.pan < 0 ? "−\(percent) L" : "+\(percent) R"
    }

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 8) {
                AppIconView(
                    appName: voice.appName,
                    bundleIdentifier: voice.bundleIdentifier,
                    pid: voice.pid,
                    color: voiceColor,
                    size: 26
                )
                VStack(alignment: .leading, spacing: 1.5) {
                    Text(voice.appName)
                        .font(theme.ui(11, weight: .semibold))
                        .foregroundStyle(theme.ink)
                        .lineLimit(1)
                    Text("\(voice.noteName) · \(panShort)")
                        .font(theme.mono(8.5, weight: .medium))
                        .foregroundStyle(theme.muted)
                        .lineLimit(1)
                }
            }
            .padding(.leading, 6)
            .padding(.trailing, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(theme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(isSelected ? voiceColor : theme.hairline.opacity(0.95), lineWidth: isSelected ? 1.6 : 1)
            )
            .shadow(color: theme.shadow, radius: hovering ? 8 : 5, x: 0, y: hovering ? 4 : 3)
            .shadow(color: voiceColor.opacity(isSelected ? 0.38 : 0), radius: 9)
            .scaleEffect(reduceMotion ? 1 : (hovering ? 1.025 : (isSelected ? 1.015 : 1)))
            .opacity(isDimmed ? 0.34 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: hovering)
        .help("\(voice.appName) · \(voice.noteName) · \(voice.panDescription)")
        .accessibilityIdentifier("voice-\(voice.id)")
        .accessibilityLabel("\(voice.appName), note \(voice.noteName)")
        .accessibilityValue(accessibilityValue)
        .accessibilityHint("Selects this voice. Press S to solo it.")
    }

    private var accessibilityValue: String {
        var parts = [voice.panDescription, "body \(Int((voice.bodyAmount * 100).rounded())) percent"]
        if isSoloed { parts.append("soloed") }
        if isSelected { parts.append("selected") }
        return parts.joined(separator: ", ")
    }
}
