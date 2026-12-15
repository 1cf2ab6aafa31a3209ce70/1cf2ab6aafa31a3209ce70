import GamePlatform
import SwiftUI

struct PanelShiftHome: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ObservedObject var session: UnscrewTitleSession
    let actions: ShellHomeActions

    private static let navy = Color(red: 0.035, green: 0.090, blue: 0.145)
    private static let brass = Color(red: 0.973, green: 0.784, blue: 0.494)

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Panel Shift")
                .font(.largeTitle.weight(.black))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("shell.menu")

            if !dynamicTypeSize.isAccessibilitySize {
                Color.clear
                    .aspectRatio(2, contentMode: .fit)
                    .overlay {
                        Image("PanelShiftHero").resizable().scaledToFill()
                    }
                    .clipShape(.rect(cornerRadius: 14))
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }

            VStack(spacing: 8) {
                Button(action: actions.start) {
                    actionLabel(session.homeActionLabel, systemImage: "play.fill")
                        .foregroundStyle(Self.navy)
                }
                .buttonStyle(.borderedProminent)
                .tint(Self.brass)
                .disabled(!actions.canStart)
                .accessibilityIdentifier("shell.start")

                Button(action: actions.showSettings) {
                    actionLabel("Settings", systemImage: "gearshape")
                        .foregroundStyle(.white)
                }
                .buttonStyle(.bordered)
                .tint(.white)
                .accessibilityIdentifier("shell.settings")
            }
            .buttonBorderShape(.roundedRectangle(radius: 12))

            Text("Unscrew the panels and let them swing. Drop a panel to make room in the rack.")
                .foregroundStyle(.white.opacity(0.84))
                .accessibilityIdentifier("shell.menu.instructions")
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Self.navy, in: .rect(cornerRadius: 24))
        .task { await session.loadHomePreview() }
    }

    private func actionLabel(_ title: String, systemImage: String) -> some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                Text(title)
            } else {
                Label(title, systemImage: systemImage)
            }
        }
        .font(.headline)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, minHeight: 44)
    }
}
