import SwiftUI
import WidgetKit

/// Test builds only: the widgets drawn at their real sizes inside the app, so the cloud test run
/// can photograph them and press their buttons. The buttons open the same links as on the Home Screen.
struct WidgetGallery: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let snapshot = model.widgetSnapshot()
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heading("Home Screen")
                HStack(spacing: 18) {
                    SmallFace(snapshot: snapshot)
                        .padding(16)
                        .frame(width: 170, height: 170)
                        .background(Face.ground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(edge(22))
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("widget-small")
                }
                MediumFace(snapshot: snapshot)
                    .padding(16)
                    .frame(width: 358, height: 170)
                    .background(Face.ground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(edge(22))
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("widget-medium")

                heading("Lock Screen")
                HStack(spacing: 16) {
                    CircularFace()
                        .frame(width: 76, height: 76)
                        .clipShape(Circle())
                        .accessibilityIdentifier("widget-circular")
                    RectangularFace(snapshot: snapshot)
                        .frame(width: 172, height: 76)
                        .accessibilityIdentifier("widget-rectangular")
                }
                .foregroundStyle(.white)
                .padding(16)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.16, green: 0.2, blue: 0.3), Color(red: 0.06, green: 0.07, blue: 0.1)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            LinearGradient(
                colors: [Color(red: 0.22, green: 0.24, blue: 0.3), Color(red: 0.1, green: 0.11, blue: 0.14)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        )
        .environment(\.colorScheme, .dark)
    }

    private func edge(_ radius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .stroke(.white.opacity(0.08), lineWidth: 1)
    }

    private func heading(_ text: String) -> some View {
        Text(verbatim: text.uppercased())
            .font(Theme.label(14))
            .tracking(0.8)
            .foregroundStyle(.white.opacity(0.7))
    }
}
