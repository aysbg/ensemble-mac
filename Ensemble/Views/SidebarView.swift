import SwiftUI

struct SidebarView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    private var theme: EnsembleTheme { EnsembleTheme(colorScheme: colorScheme) }
    private var reduceMotion: Bool { Motion.reduce(systemReduceMotion) }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 700
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    brand(compact: compact)
                    if !compact {
                        subtitle
                    }
                    Hairline(theme: theme)
                        .padding(.top, compact ? 14 : 22)
                        .padding(.bottom, compact ? 11 : 16)
                    moodList(compact: compact)
                    Hairline(theme: theme)
                        .padding(.top, compact ? 5 : 8)
                        .padding(.bottom, compact ? 11 : 16)
                    inspector(compact: compact)
                    Spacer(minLength: compact ? 8 : 26)
                    controls(compact: compact)
                }
                .padding(.horizontal, 26)
                .padding(.top, compact ? 32 : 48)
                .padding(.bottom, compact ? 13 : 20)
                .frame(minHeight: proxy.size.height, alignment: .top)
            }
            .background(theme.rail)
        }
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(theme.hairline)
                .frame(width: 1)
                .accessibilityHidden(true)
        }
    }

    private func brand(compact: Bool) -> some View {
        HStack(spacing: 12) {
            PaneMark(theme: theme, size: compact ? 28 : 32, accentIndex: 0)
            Text("ENSEMBLE")
                .font(theme.serif(compact ? 19 : 21, weight: .semibold))
                .tracking(2.3)
                .foregroundStyle(theme.ink)
                .accessibilityAddTraits(.isHeader)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Ensemble")
    }

    private var subtitle: some View {
        Text("A living score for your desktop. Every window is a voice.")
            .font(theme.serif(13.5))
            .italic()
            .foregroundStyle(theme.muted)
            .lineSpacing(2.5)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 18)
    }

    private func moodList(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Mood")
                .kicker(theme)
                .padding(.bottom, compact ? 5 : 8)
            ForEach(Array(Mood.allCases.enumerated()), id: \.element.id) { index, mood in
                MoodRow(
                    mood: mood,
                    index: index,
                    isSelected: model.mood == mood,
                    compact: compact,
                    theme: theme
                ) {
                    model.setMood(mood)
                }
            }
        }
    }

    @ViewBuilder
    private func inspector(compact: Bool) -> some View {
        if let voice = model.selectedVoice {
            SelectedVoiceInspector(
                voice: voice,
                isSoloed: model.isSelectedVoiceSoloed,
                theme: theme,
                onToggleSolo: { model.toggleSolo() },
                onClear: { model.clearSelection() }
            )
        } else if !compact {
            VStack(alignment: .leading, spacing: 0) {
                Text("The field")
                    .kicker(theme)
                    .padding(.bottom, 9)
                Text("Higher windows sing higher. Left and right place them in space. Bigger windows have more body.")
                    .font(theme.serif(14.5))
                    .foregroundStyle(theme.muted)
                    .lineSpacing(3.2)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Click a voice to inspect it. Press S to solo.")
                    .font(theme.ui(10.5))
                    .foregroundStyle(theme.faint)
                    .padding(.top, 10)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func controls(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Hairline(theme: theme)
                .padding(.bottom, compact ? 12 : 16)

            HStack(spacing: 14) {
                Button {
                    model.togglePlayback()
                } label: {
                    ZStack {
                        Circle()
                            .fill(theme.ink)
                            .frame(width: 52, height: 52)
                        Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(theme.paper)
                            .offset(x: model.isPlaying ? 0 : 1.5)
                    }
                }
                .buttonStyle(PlainPlayButtonStyle(reduceMotion: reduceMotion))
                .accessibilityIdentifier("toggle-playback")
                .accessibilityLabel(model.isPlaying ? "Pause live score" : "Play live score")
                .accessibilityHint("Space bar")

                VStack(alignment: .leading, spacing: 3) {
                    Text(statusTitle)
                        .font(theme.ui(11.5, weight: .bold))
                        .tracking(0.9)
                        .foregroundStyle(model.audioError != nil ? theme.accent : theme.ink)
                    Text(statusHint)
                        .font(theme.ui(10))
                        .foregroundStyle(theme.muted)
                }
            }

            Button {
                model.toggleHold()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: model.isHeld ? "lock.fill" : "lock.open")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text(model.isHeld ? "Held — release the chord" : "Hold the chord")
                        .font(theme.ui(11.5, weight: .medium))
                    Spacer(minLength: 6)
                    Text("H")
                        .font(theme.mono(9, weight: .medium))
                        .foregroundStyle(theme.faint)
                }
                .foregroundStyle(model.isHeld ? theme.accent : theme.ink)
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(model.isHeld ? theme.accent.opacity(0.10) : theme.surface.opacity(0.55))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(model.isHeld ? theme.accent.opacity(0.55) : theme.hairline, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .disabled(!model.canHold)
            .opacity(model.canHold ? 1 : 0.42)
            .padding(.top, compact ? 10 : 14)
            .accessibilityIdentifier("toggle-hold")
            .accessibilityLabel(model.isHeld ? "Release held chord" : "Hold the chord")
            .accessibilityHint("Freezes the current voices while windows keep moving. Shortcut H.")
            .accessibilityValue(model.isHeld ? "Held" : "Live")

            HStack(spacing: 9) {
                Text("Vol")
                    .kicker(theme)
                Slider(
                    value: Binding(
                        get: { model.volume },
                        set: { model.setVolume($0) }
                    ),
                    in: 0...1
                )
                .controlSize(.mini)
                .tint(theme.ink)
                .accessibilityIdentifier("volume")
                .accessibilityLabel("Volume")
                .accessibilityValue("\(Int((model.volume * 100).rounded())) percent")
                Text("\(Int((model.volume * 100).rounded()))")
                    .font(theme.mono(9.5, weight: .medium))
                    .foregroundStyle(theme.faint)
                    .frame(width: 22, alignment: .trailing)
                    .monospacedDigit()
            }
            .padding(.top, compact ? 9 : 13)

            Text("Local only · No permissions")
                .font(theme.mono(8.5, weight: .medium))
                .tracking(0.6)
                .foregroundStyle(theme.faint.opacity(0.9))
                .padding(.top, compact ? 10 : 15)
        }
    }

    private var statusTitle: String {
        if model.audioError != nil { return "AUDIO ERROR" }
        if !model.isPlaying { return "PAUSED" }
        if model.isHeld { return "HELD" }
        if model.isFullScreenFrozen { return "FROZEN" }
        return "LIVE"
    }

    private var statusHint: String {
        if model.isHeld { return "H to release · Space to pause" }
        if model.isFullScreenFrozen { return "Full screen · voices return when you exit" }
        if model.isPlaying { return "Space to pause · H to hold" }
        return "Space to play"
    }
}

// MARK: - Mood row

private struct MoodRow: View {
    let mood: Mood
    let index: Int
    let isSelected: Bool
    let compact: Bool
    let theme: EnsembleTheme
    let action: () -> Void

    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    private var reduceMotion: Bool { Motion.reduce(systemReduceMotion) }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(index + 1)")
                    .font(theme.mono(compact ? 8.5 : 9, weight: .medium))
                    .foregroundStyle(theme.faint)
                    .frame(width: 10, alignment: .leading)

                Text(mood.title)
                    .font(theme.serif(compact ? 19 : 21, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? theme.accent : (hovering ? theme.ink : theme.ink.opacity(0.92)))
                    .fixedSize(horizontal: true, vertical: false)

                Spacer(minLength: 4)

                Text(mood.subtitle)
                    .font(theme.ui(compact ? 9 : 9.5))
                    .foregroundStyle(theme.muted)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .frame(width: 106, alignment: .leading)

                Circle()
                    .fill(isSelected ? theme.accent : Color.clear)
                    .frame(width: 6, height: 6)
            }
            .padding(.vertical, compact ? 7.5 : 10.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(theme.hairlineSoft)
                .frame(height: 1)
        }
        .onHover { hovering = $0 }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: hovering)
        .accessibilityIdentifier("mood-\(mood.rawValue)")
        .accessibilityLabel("\(mood.title) mood")
        .accessibilityValue(isSelected ? "\(mood.subtitle), selected" : mood.subtitle)
        .accessibilityHint("Changes the scale and instruments. Shortcut \(index + 1).")
    }
}

// MARK: - Selected voice inspector

private struct SelectedVoiceInspector: View {
    let voice: Voice
    let isSoloed: Bool
    let theme: EnsembleTheme
    let onToggleSolo: () -> Void
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Selected voice")
                .kicker(theme)
                .padding(.bottom, 9)

            HStack(spacing: 8) {
                AppIconView(
                    appName: voice.appName,
                    bundleIdentifier: voice.bundleIdentifier,
                    pid: voice.pid,
                    color: theme.voiceColor(voice.colorIndex),
                    size: 24
                )
                Text("\(voice.appName) · \(voice.noteName)")
                    .font(theme.serif(17, weight: .semibold))
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(voice.appName), note \(voice.noteName)")

            Text("\(voice.panDescription.capitalized). \(voice.instrument.displayName.capitalized). Body \(Int((voice.bodyAmount * 100).rounded()))%.")
                .font(theme.ui(11))
                .foregroundStyle(theme.muted)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 5)

            if isSoloed {
                Text("Soloed — only this voice is audible.")
                    .font(theme.ui(10.5, weight: .semibold))
                    .foregroundStyle(theme.accent)
                    .padding(.top, 6)
            } else {
                Text("Press S to solo this voice.")
                    .font(theme.ui(10.5))
                    .foregroundStyle(theme.faint)
                    .padding(.top, 6)
            }

            HStack(spacing: 7) {
                inspectorButton(isSoloed ? "Release solo" : "Solo", action: onToggleSolo)
                inspectorButton("Clear", action: onClear)
            }
            .padding(.top, 10)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func inspectorButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(theme.ui(10.5, weight: .semibold))
                .foregroundStyle(theme.ink)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(theme.surface.opacity(0.75))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .stroke(theme.hairline, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(title == "Clear" ? "clear-voice" : "toggle-solo")
        .accessibilityLabel(title)
    }
}

// MARK: - Helpers

private struct PlainPlayButtonStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.94 : 1.0))
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension Instrument {
    var displayName: String {
        switch self {
        case .bell: return "bell"
        case .glass: return "glass"
        case .piano: return "felt piano"
        case .strings: return "warm strings"
        case .pad: return "pad"
        case .mallet: return "mallet"
        case .pluck: return "pluck"
        case .drone: return "drone"
        case .bass: return "bass"
        }
    }
}
