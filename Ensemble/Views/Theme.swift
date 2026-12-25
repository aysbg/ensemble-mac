import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}

struct EnsembleTheme {
    let colorScheme: ColorScheme

    let paper: Color
    let rail: Color
    let surface: Color
    let ink: Color
    let muted: Color
    let faint: Color
    let hairline: Color
    let hairlineSoft: Color
    let accent: Color
    let teal: Color
    let ochre: Color
    let slate: Color
    let rose: Color
    let shadow: Color
    let scrim: Color
    let voiceColors: [Color]

    init(colorScheme: ColorScheme) {
        self.colorScheme = colorScheme
        if colorScheme == .dark {
            paper = Color(hex: 0x111820)
            rail = Color(hex: 0x0C1218)
            surface = Color(hex: 0x17212B)
            ink = Color(hex: 0xF2EADB)
            muted = Color(hex: 0xA3A39B)
            faint = Color(hex: 0x85919D)
            hairline = Color(hex: 0x2A3642)
            hairlineSoft = Color(hex: 0x1F2A34)
            accent = Color(hex: 0xF07A54)
            teal = Color(hex: 0x63B7AC)
            ochre = Color(hex: 0xE0B35A)
            slate = Color(hex: 0x7EA0CC)
            rose = Color(hex: 0xD9869B)
            shadow = Color.black.opacity(0.50)
            scrim = Color(hex: 0x0A0F14, opacity: 0.72)
            voiceColors = [accent, teal, ochre, slate, rose]
        } else {
            paper = Color(hex: 0xF7F2E7)
            rail = Color(hex: 0xEFE7D8)
            surface = Color(hex: 0xFBF7EE)
            ink = Color(hex: 0x1B2430)
            muted = Color(hex: 0x6F6758)
            faint = Color(hex: 0x706654)
            hairline = Color(hex: 0xD6CCBA)
            hairlineSoft = Color(hex: 0xE3DACB)
            accent = Color(hex: 0xB34223)
            teal = Color(hex: 0x2E6F6A)
            ochre = Color(hex: 0x8A601E)
            slate = Color(hex: 0x3E5C86)
            rose = Color(hex: 0xA84A5E)
            shadow = Color(hex: 0x1B2430, opacity: 0.13)
            scrim = Color(hex: 0x1B2430, opacity: 0.55)
            voiceColors = [accent, teal, ochre, slate, rose]
        }
    }

    func voiceColor(_ index: Int) -> Color {
        voiceColors[((index % voiceColors.count) + voiceColors.count) % voiceColors.count]
    }

    // Type ramp -------------------------------------------------------------

    func displayFont(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .serif)
    }

    func serif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    func ui(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    func kickerFont() -> Font {
        .system(size: 9.5, weight: .bold)
    }
}

enum Motion {
    /// QA hook for verifying the Reduce Motion branches without changing a
    /// system accessibility setting. The system value is always honored.
    static var forcedReduceMotion: Bool {
        ProcessInfo.processInfo.environment["ENSEMBLE_FORCE_REDUCE_MOTION"] == "1"
    }

    static var forcedMotion: Bool {
        ProcessInfo.processInfo.environment["ENSEMBLE_FORCE_MOTION"] == "1"
    }

    static func reduce(_ system: Bool) -> Bool {
        if forcedReduceMotion { return true }
        if forcedMotion { return false }
        return system
    }
}

extension View {
    /// Tracked-out uppercase micro label used for section kickers.
    func kicker(_ theme: EnsembleTheme) -> some View {
        self
            .font(theme.kickerFont())
            .tracking(1.45)
            .textCase(.uppercase)
            .foregroundStyle(theme.faint)
    }
}
