import AppKit
import CoreGraphics
import Foundation

/// Places voice chips near their true desktop position, then separates
/// overlapping chips so labels stay readable. The displacement is small in
/// normal use and only grows when several windows sit on top of each other.
enum VoiceLayout {
    struct ChipMetrics {
        let width: CGFloat
        let height: CGFloat
    }

    static let chipHeight: CGFloat = 40
    static let gap: CGFloat = 7
    static let edgeInset: CGFloat = 5

    static func metrics(for voice: Voice) -> ChipMetrics {
        let nameFont = NSFont.systemFont(ofSize: 11, weight: .semibold)
        let noteFont = NSFont.monospacedSystemFont(ofSize: 8.5, weight: .medium)
        let nameWidth = (voice.appName as NSString).size(withAttributes: [.font: nameFont]).width
        let panShort: String
        let percent = Int((abs(voice.pan) * 100).rounded())
        if percent <= 1 {
            panShort = "centre"
        } else {
            panShort = voice.pan < 0 ? "−\(percent) L" : "+\(percent) R"
        }
        let note = "\(voice.noteName) · \(panShort)"
        let noteWidth = (note as NSString).size(withAttributes: [.font: noteFont]).width
        // 6 leading + 26 icon + 8 gap + text + 10 trailing + 2 border.
        let textWidth = max(nameWidth, noteWidth)
        let width = min(max(104, 52 + ceil(textWidth)), 190)
        return ChipMetrics(width: width, height: chipHeight)
    }

    /// Returns stage-local pixel centers keyed by voice id.
    static func resolve(voices: [Voice], stageSize: CGSize) -> [UInt32: CGPoint] {
        guard !voices.isEmpty else { return [:] }
        let stageW = max(stageSize.width, 1)
        let stageH = max(stageSize.height, 1)

        var sizes: [ChipMetrics] = []
        var pos: [CGPoint] = []
        for voice in voices {
            let m = metrics(for: voice)
            sizes.append(m)
            let desired = CGPoint(x: voice.unitPoint.x * stageW, y: voice.unitPoint.y * stageH)
            pos.append(clamp(desired, metric: m, stageW: stageW, stageH: stageH))
        }

        let count = voices.count
        guard count > 1, stageW > 80, stageH > 60 else {
            var result: [UInt32: CGPoint] = [:]
            for i in 0..<count { result[voices[i].id] = pos[i] }
            return result
        }

        // Deterministic pair relaxation. Horizontal displacement is preferred
        // when it is close to the vertical overlap, because y carries pitch.
        for _ in 0..<80 {
            var moved = false
            for i in 0..<count {
                for j in (i + 1)..<count {
                    let a = sizes[i]
                    let b = sizes[j]
                    let dx = pos[j].x - pos[i].x
                    let dy = pos[j].y - pos[i].y
                    let overlapX = (a.width + b.width) / 2 + gap - abs(dx)
                    let overlapY = (a.height + b.height) / 2 + gap - abs(dy)
                    guard overlapX > 0, overlapY > 0 else { continue }
                    moved = true
                    if overlapX <= overlapY * 1.6 {
                        let direction: CGFloat
                        if dx > 0.001 { direction = 1 }
                        else if dx < -0.001 { direction = -1 }
                        else { direction = i < j ? -1 : 1 }
                        let push = overlapX * 0.28
                        pos[i].x -= direction * push
                        pos[j].x += direction * push
                    } else {
                        let direction: CGFloat
                        if dy > 0.001 { direction = 1 }
                        else if dy < -0.001 { direction = -1 }
                        else { direction = i < j ? -1 : 1 }
                        let push = overlapY * 0.28
                        pos[i].y -= direction * push
                        pos[j].y += direction * push
                    }
                }
            }
            for i in 0..<count {
                pos[i] = clamp(pos[i], metric: sizes[i], stageW: stageW, stageH: stageH)
            }
            if !moved { break }
        }

        var result: [UInt32: CGPoint] = [:]
        for i in 0..<count { result[voices[i].id] = pos[i] }
        return result
    }

    private static func clamp(_ point: CGPoint, metric: ChipMetrics, stageW: CGFloat, stageH: CGFloat) -> CGPoint {
        let halfW = metric.width / 2 + edgeInset
        let halfH = metric.height / 2 + edgeInset
        return CGPoint(
            x: min(max(point.x, halfW), max(halfW, stageW - halfW)),
            y: min(max(point.y, halfH), max(halfH, stageH - halfH))
        )
    }
}
