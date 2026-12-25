import AppKit
import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openWindow) private var openWindow

    private var theme: EnsembleTheme { EnsembleTheme(colorScheme: colorScheme) }

    var body: some View {
        HStack(spacing: 0) {
            SidebarView()
                .frame(width: 304)
            ScoreView()
        }
        .background(theme.paper)
        .frame(minWidth: 900, minHeight: 620)
        .background(WindowConfigurator())
        .ignoresSafeArea(.container, edges: .top)
        .onAppear {
            model.openMainWindowAction = {
                openWindow(id: "main")
                NSApp.activate(ignoringOtherApps: true)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshNow()
        }
    }
}

struct MenuBarView: View {
    let onOpen: () -> Void
    let onQuit: () -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme

    private var theme: EnsembleTheme { EnsembleTheme(colorScheme: colorScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                PaneMark(theme: theme, size: 22, accentIndex: 0)
                Text("ENSEMBLE")
                    .font(theme.serif(14, weight: .semibold))
                    .tracking(1.9)
                    .foregroundStyle(theme.ink)
                Spacer()
                Text(model.voiceCount == 1 ? "1 VOICE" : "\(model.voiceCount) VOICES")
                    .font(theme.mono(8.5, weight: .bold))
                    .tracking(0.7)
                    .foregroundStyle(theme.faint)
            }

            Text(model.pieceTitle)
                .font(theme.serif(21, weight: .regular))
                .foregroundStyle(theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 10)
                .accessibilityAddTraits(.isHeader)

            Text(model.programNote)
                .font(theme.serif(12.5))
                .italic()
                .foregroundStyle(theme.muted)
                .lineSpacing(2.2)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)

            Hairline(theme: theme)
                .padding(.vertical, 12)

            HStack(spacing: 8) {
                Button {
                    model.togglePlayback()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text(model.isPlaying ? "Pause" : "Play")
                            .font(theme.ui(11.5, weight: .semibold))
                    }
                    .foregroundStyle(theme.paper)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous).fill(theme.ink)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("mb-toggle-playback")
                .accessibilityLabel(model.isPlaying ? "Pause live score" : "Play live score")

                Button {
                    model.toggleHold()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: model.isHeld ? "lock.fill" : "lock.open")
                            .font(.system(size: 10, weight: .semibold))
                        Text(model.isHeld ? "Release" : "Hold")
                            .font(theme.ui(11.5, weight: .semibold))
                    }
                    .foregroundStyle(model.isHeld ? theme.accent : theme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(model.isHeld ? theme.accent.opacity(0.10) : theme.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(model.isHeld ? theme.accent.opacity(0.55) : theme.hairline, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(!model.canHold)
                .opacity(model.canHold ? 1 : 0.42)
                .accessibilityIdentifier("mb-toggle-hold")
                .accessibilityLabel(model.isHeld ? "Release held chord" : "Hold the chord")
            }

            Text("Mood")
                .kicker(theme)
                .padding(.top, 14)
                .padding(.bottom, 6)

            HStack(spacing: 5) {
                ForEach(Mood.allCases) { mood in
                    let selected = model.mood == mood
                    Button {
                        model.setMood(mood)
                    } label: {
                        Text(mood.title)
                            .font(theme.ui(10.5, weight: selected ? .semibold : .medium))
                            .foregroundStyle(selected ? theme.accent : theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(selected ? theme.accent.opacity(0.10) : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .stroke(selected ? theme.accent.opacity(0.55) : theme.hairline, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("mb-mood-\(mood.rawValue)")
                    .accessibilityLabel("\(mood.title) mood")
                    .accessibilityValue(selected ? "Selected" : "")
                }
            }

            Hairline(theme: theme)
                .padding(.vertical, 12)

            Button(action: onOpen) {
                HStack(spacing: 7) {
                    Image(systemName: "macwindow")
                        .font(.system(size: 11, weight: .semibold))
                    Text("Open Ensemble")
                        .font(theme.ui(11.5, weight: .semibold))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9, weight: .semibold))
                        .opacity(0.6)
                }
                .foregroundStyle(theme.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(theme.hairline, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("mb-open")
            .accessibilityLabel("Open the Ensemble window")

            Button(action: onQuit) {
                Text("Quit Ensemble")
                    .font(theme.ui(10.5, weight: .medium))
                    .foregroundStyle(theme.muted)
                    .padding(.top, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("mb-quit")
            .accessibilityLabel("Quit Ensemble")
        }
        .padding(18)
        .frame(width: 304, height: 336, alignment: .top)
        .background(theme.paper)
    }
}
