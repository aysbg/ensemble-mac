import SwiftUI

struct EmptyStageView: View {
    let theme: EnsembleTheme
    let onOpen: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            PaneMark(theme: theme, size: 58, accentIndex: 0)
                .padding(.bottom, 16)

            Text("A quiet stage")
                .kicker(theme)
                .padding(.bottom, 8)

            Text("Open a window.\nIt will sing.")
                .font(theme.serif(30, weight: .regular))
                .foregroundStyle(theme.ink)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Text("Ensemble turns the windows on your desktop into a living ambient score. Higher windows sing higher, left and right place them in space, bigger windows have more body.")
                .font(theme.serif(14.5))
                .foregroundStyle(theme.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(3.4)
                .frame(maxWidth: 430)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 14)

            Button(action: onOpen) {
                HStack(spacing: 8) {
                    Image(systemName: "macwindow")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("Open a TextEdit window")
                        .font(theme.ui(11.5, weight: .semibold))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10, weight: .semibold))
                        .opacity(0.7)
                }
                .foregroundStyle(theme.ink)
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(theme.hairline, lineWidth: 1)
                )
                .shadow(color: theme.shadow.opacity(0.6), radius: 5, y: 2)
            }
            .buttonStyle(.plain)
            .padding(.top, 20)
            .accessibilityIdentifier("open-starter")
            .accessibilityHint("Opens a starter document in TextEdit so a voice appears.")
            .accessibilityLabel("Open a TextEdit window")

            Text("NO PERMISSIONS · NO ACCOUNT · NOTHING LEAVES YOUR MAC")
                .font(theme.mono(8.5, weight: .medium))
                .tracking(0.8)
                .foregroundStyle(theme.faint)
                .padding(.top, 18)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: 500)
    }
}
