import SwiftUI

struct ScoreView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    private var reduceMotion: Bool { Motion.reduce(systemReduceMotion) }
    private var theme: EnsembleTheme { EnsembleTheme(colorScheme: colorScheme) }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let headerHeight: CGFloat = 86
            let footerHeight: CGFloat = 98
            let leftAxis: CGFloat = 56
            let bottomAxis: CGFloat = 30
            let rightPad: CGFloat = 26
            let stage = CGRect(
                x: leftAxis,
                y: headerHeight,
                width: max(size.width - leftAxis - rightPad, 140),
                height: max(size.height - headerHeight - footerHeight - bottomAxis, 140)
            )

            ZStack(alignment: .topLeading) {
                theme.paper

                StaffBackground(stage: stage, mood: model.mood, theme: theme)

                if !reduceMotion {
                    VoiceTrailsView(voices: model.voices, stage: stage, theme: theme)
                        .frame(width: size.width, height: size.height, alignment: .topLeading)
                }

                if model.voices.isEmpty {
                    EmptyStageView(theme: theme) {
                        model.openStarterWindow()
                    }
                    .frame(width: stage.width, height: stage.height)
                    .position(x: stage.midX, y: stage.midY)
                    .transition(.opacity)
                }

                voiceLayer(stage: stage)

                pitchAxis(stage: stage)
                panAxis(stage: stage)
                header(stage: stage)
                    .frame(width: size.width, height: headerHeight, alignment: .top)
                    .position(x: size.width / 2, y: headerHeight / 2)
                footer(stage: stage)
                    .frame(width: size.width, height: footerHeight, alignment: .bottom)
                    .position(x: size.width / 2, y: size.height - footerHeight / 2)

                if let error = model.audioError {
                    AudioErrorBanner(message: error, theme: theme) {
                        model.retryAudio()
                    }
                    .frame(width: min(stage.width - 24, 520))
                    .position(x: stage.midX, y: stage.minY + 32)
                    .zIndex(30)
                    .transition(.opacity)
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .clipped()
        }
        .background(theme.paper)
    }

    // MARK: Voices

    private func voiceLayer(stage: CGRect) -> some View {
        let placements = VoiceLayout.resolve(voices: model.voices, stageSize: stage.size)
        return ZStack(alignment: .topLeading) {
            ForEach(model.voices) { voice in
                VoiceChipView(
                    voice: voice,
                    isSelected: model.selectedVoiceID == voice.id,
                    isSoloed: model.soloedVoiceID == voice.id,
                    isDimmed: model.soloedVoiceID != nil && model.soloedVoiceID != voice.id,
                    theme: theme,
                    reduceMotion: reduceMotion
                ) {
                    model.selectVoice(voice.id)
                }
                .position(
                    x: stage.minX + (placements[voice.id]?.x ?? voice.unitPoint.x * stage.width),
                    y: stage.minY + (placements[voice.id]?.y ?? voice.unitPoint.y * stage.height)
                )
                .zIndex(zIndex(for: voice))
            }
        }
        .frame(width: stage.width + stage.minX, height: stage.height + stage.minY, alignment: .topLeading)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.38), value: model.voices.map(\.id))
    }

    private func zIndex(for voice: Voice) -> Double {
        if model.selectedVoiceID == voice.id { return 10 }
        if model.soloedVoiceID == voice.id { return 9 }
        return 1
    }

    // MARK: Header

    private func header(stage: CGRect) -> some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(stageLabel)
                    .kicker(theme)
                PieceTitleView(title: model.pieceTitle, theme: theme, size: 36)
                    .frame(maxWidth: 520, alignment: .leading)
            }

            Spacer(minLength: 10)

            VStack(alignment: .trailing, spacing: 4) {
                Text(model.voiceCount == 1 ? "1 VOICE" : "\(model.voiceCount) VOICES")
                    .font(theme.mono(10, weight: .bold))
                    .tracking(0.7)
                    .foregroundStyle(theme.ink)
                TimelineView(.periodic(from: .now, by: 20)) { context in
                    Text("\(model.mood.scaleName) · \(Self.clockString(context.date))")
                        .font(theme.mono(9))
                        .foregroundStyle(theme.muted)
                }
                StatusBadge(text: badgeText, color: badgeColor)
                    .padding(.top, 3)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.leading, stage.minX)
        .padding(.trailing, 26)
        .padding(.top, 23)
    }

    private var stageLabel: String {
        if model.isHeld { return "Held score" }
        if !model.isPlaying { return "Paused score" }
        if model.isFullScreenFrozen { return "Full-screen score" }
        if model.voices.isEmpty { return "Quiet score" }
        return "Live score"
    }

    private var badgeText: String {
        if model.audioError != nil { return "AUDIO ERROR" }
        if !model.isPlaying { return "PAUSED" }
        if model.isHeld { return "HELD" }
        if model.isFullScreenFrozen { return "FROZEN" }
        if model.voices.isEmpty { return "WAITING" }
        return "LISTENING"
    }

    private var badgeColor: Color {
        if model.audioError != nil { return theme.accent }
        if !model.isPlaying { return theme.muted }
        if model.isHeld { return theme.ochre }
        if model.isFullScreenFrozen { return theme.ochre }
        if model.voices.isEmpty { return theme.muted }
        return theme.accent
    }

    // MARK: Axes

    private func pitchAxis(stage: CGRect) -> some View {
        let pitches: [Double] = [1.0, 0.75, 0.5, 0.25, 0.0]
        return ZStack(alignment: .topLeading) {
            ForEach(Array(pitches.enumerated()), id: \.offset) { _, pitch in
                let midi = model.mood.midi(forNormalizedPitch: pitch)
                let y = stage.maxY - CGFloat(pitch) * stage.height
                Text(MusicTheory.noteName(forMIDI: midi))
                    .font(theme.mono(9, weight: .medium))
                    .foregroundStyle(theme.faint)
                    .frame(width: 34, alignment: .trailing)
                    .position(x: stage.minX - 20, y: y)
            }
        }
        .frame(width: stage.minX, height: stage.height + stage.minY, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func panAxis(stage: CGRect) -> some View {
        HStack {
            Text("← LEFT")
            Spacer()
            Text("CENTRE")
            Spacer()
            Text("RIGHT →")
        }
        .font(theme.mono(9, weight: .medium))
        .tracking(0.6)
        .foregroundStyle(theme.faint)
        .frame(width: stage.width)
        .position(x: stage.midX, y: stage.maxY + 18)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Footer

    private func footer(stage: CGRect) -> some View {
        VStack(spacing: 0) {
            Hairline(theme: theme)
            HStack(alignment: .top, spacing: 14) {
                noteBadge
                    .padding(.top, 1)
                noteText
                    .frame(maxWidth: .infinity, alignment: .leading)
                if ProgramNoteService.isFoundationModelAvailable(), !model.voices.isEmpty {
                    Button {
                        model.regenerateNote()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(model.isGeneratingNote ? theme.faint : theme.muted)
                            .frame(width: 24, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(model.isGeneratingNote)
                    .help("Write a new program note (R)")
                    .accessibilityIdentifier("regenerate-note")
                    .accessibilityLabel("Write a new program note")
                }
            }
            .padding(.top, 13)
        }
        .padding(.leading, stage.minX)
        .padding(.trailing, 26)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private var noteBadge: some View {
        if model.isGeneratingNote {
            HStack(spacing: 5) {
                ProgressView()
                    .controlSize(.mini)
                    .scaleEffect(0.62)
                    .frame(width: 10, height: 10)
                Text("WRITING NOTE")
                    .font(theme.mono(8.5, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(theme.teal)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .overlay(Capsule().stroke(theme.teal.opacity(0.4), lineWidth: 1))
            .accessibilityLabel("Writing a program note on device")
        } else {
            let color: Color = model.noteSource == .foundationModel ? theme.teal : theme.muted
            Text(model.noteSource.badge)
                .font(theme.mono(8.5, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(color)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .overlay(Capsule().stroke(color.opacity(0.42), lineWidth: 1))
                .accessibilityLabel(model.noteSource == .foundationModel ? "Program note written on device" : "Field note")
        }
    }

    private var noteText: some View {
        let title = Text(model.pieceTitle)
            .font(theme.serif(16.5, weight: .semibold))
            .foregroundColor(theme.ink)
        let note = Text(". " + model.programNote)
            .font(theme.serif(16.5))
            .italic()
            .foregroundColor(theme.ink.opacity(0.88))
        return Text("\(title)\(note)")
            .lineSpacing(2.5)
            .lineLimit(3)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
            .accessibilityLabel("\(model.pieceTitle). \(model.programNote)")
    }

    static func clockString(_ date: Date) -> String {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        return String(format: "%d:%02d", hour, minute)
    }
}

// MARK: - Staff background

private struct StaffBackground: View {
    let stage: CGRect
    let mood: Mood
    let theme: EnsembleTheme

    var body: some View {
        Canvas { context, _ in
            let degrees = mood.octaves * mood.intervals.count + 1
            if degrees > 1 {
                for index in 0..<degrees {
                    let fraction = CGFloat(index) / CGFloat(degrees - 1)
                    let y = stage.maxY - fraction * stage.height
                    let isRoot = index % mood.intervals.count == 0
                    let opacity: Double = isRoot ? 0.105 : 0.038
                    var line = Path()
                    line.move(to: CGPoint(x: stage.minX, y: y))
                    line.addLine(to: CGPoint(x: stage.maxX, y: y))
                    context.stroke(
                        line,
                        with: .color(theme.ink.opacity(opacity)),
                        style: StrokeStyle(lineWidth: isRoot ? 1.0 : 0.8)
                    )
                }
            }

            for index in 0...8 {
                let fraction = CGFloat(index) / 8
                let x = stage.minX + fraction * stage.width
                var line = Path()
                line.move(to: CGPoint(x: x, y: stage.minY))
                line.addLine(to: CGPoint(x: x, y: stage.maxY))
                let center = index == 4
                context.stroke(
                    line,
                    with: .color(theme.ink.opacity(center ? 0.075 : 0.028)),
                    style: StrokeStyle(lineWidth: center ? 1.0 : 0.7)
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Trails

private struct VoiceTrailsView: View {
    let voices: [Voice]
    let stage: CGRect
    let theme: EnsembleTheme

    var body: some View {
        Canvas { context, _ in
            for voice in voices {
                let points = voice.trail
                guard points.count > 1 else { continue }
                let color = theme.voiceColor(voice.colorIndex)
                for index in 1..<points.count {
                    let a = points[index - 1]
                    let b = points[index]
                    var path = Path()
                    path.move(to: CGPoint(
                        x: stage.minX + a.x * stage.width,
                        y: stage.minY + a.y * stage.height
                    ))
                    path.addLine(to: CGPoint(
                        x: stage.minX + b.x * stage.width,
                        y: stage.minY + b.y * stage.height
                    ))
                    let progress = Double(index) / Double(points.count - 1)
                    let opacity = 0.12 + 0.55 * progress
                    context.stroke(
                        path,
                        with: .color(color.opacity(opacity)),
                        style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [2.4, 5.0])
                    )
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
