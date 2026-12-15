import MeasureEngine
import ScreenModels
import SwiftUI

/// The one screen that asks for money. It only appears when the user taps something that is paid for.
struct UpgradeSheet: View {
    /// The job that was being looked at. Its drawing is the picture on this screen.
    let kind: JobKind

    @Environment(\.dismiss) private var dismiss
    @Environment(Shop.self) private var shop
    private var prefs = Prefs()

    init(kind: JobKind = .stairs) {
        self.kind = kind
    }

    private let included: [LocalizedStringKey] = [
        "Stairs, concrete, spacing marks and area jobs with your own sizes",
        "Save any job and open it again on site",
        "Share a cut list with every pencil mark",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                Button {
                    dismiss()
                } label: {
                    RoundIcon(systemName: "xmark")
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(Text("Close"))
                .accessibilityIdentifier("closeUpgrade")
            }
            // The biggest size at which both lines fit, so a longer language never breaks a line in two.
            ViewThatFits(in: .horizontal) {
                headline(46)
                headline(40)
                headline(34)
                headline(28)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .padding(.top, 4)
            Text("No subscription. No account. Works with no signal.")
                .font(Theme.body(18))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
            // The job itself, drawn with sample sizes: what the money buys. Gives way first on a small phone.
            DiagramView(
                diagram: JobForm.sample(kind, system: prefs.system)
                    .solve(system: prefs.system, formatter: prefs.formatter) { _ in "" }.diagram,
                plate: Theme.ground
            )
            .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .padding(.vertical, 8)
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(included.enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Theme.accentInk)
                        Text(line)
                            .font(Theme.body(18, .medium))
                            .foregroundStyle(Theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.bottom, 24)
            if let notice = shop.notice {
                Text(notice)
                    .font(Theme.body(15, .medium))
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 12)
                    .accessibilityIdentifier("shopNotice")
            }
            buyButton
            Button {
                Task { await shop.restore() }
            } label: {
                Text("Restore purchase")
                    .font(Theme.body(16, .semibold))
                    .foregroundStyle(Theme.accentInk)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .disabled(shop.isBusy)
            .padding(.top, 4)
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 8)
        .background(Theme.ground.ignoresSafeArea())
        .onChange(of: shop.isPro) { _, owned in
            if owned { dismiss() }
        }
        .onDisappear {
            shop.notice = nil
        }
    }

    /// Two lines set close together, like a stencil on a crate.
    private func headline(_ size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: -size * 0.17) {
            Text("PAY ONCE.")
            Text("KEEP IT FOR GOOD.")
        }
        .font(Theme.display(size))
        .foregroundStyle(Theme.text)
        .lineLimit(1)
        .fixedSize()
    }

    @ViewBuilder
    private var buyButton: some View {
        switch shop.price {
        case .ready(let price):
            Button {
                Task { await shop.buy() }
            } label: {
                BigButtonLabel(title: String(localized: "UNLOCK FOR \(price)"), height: 72, fontSize: 30)
                    .opacity(shop.isBusy ? 0.5 : 1)
            }
            .buttonStyle(PressStyle())
            .disabled(shop.isBusy)
            .accessibilityIdentifier("buyButton")
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 72)
        case .unavailable:
            VStack(alignment: .leading, spacing: 10) {
                Text("The App Store can't be reached right now, so there is no price to show.")
                    .font(Theme.body(15, .medium))
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    Task { await shop.loadPrice() }
                } label: {
                    BigButtonLabel(title: String(localized: "TRY AGAIN"), height: 60, fontSize: 24, fill: Theme.surface, ink: Theme.text)
                }
                .buttonStyle(PressStyle())
            }
        }
    }
}
