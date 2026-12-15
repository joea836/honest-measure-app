import MeasureEngine
import SwiftUI

/// The few settings there are, behind one button on the calculator.
struct SettingsScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(Shop.self) private var shop
    @AppStorage("unitSystem") private var system = Prefs.regionSystem.rawValue
    @AppStorage("precision") private var precision = FractionPrecision.sixteenth.rawValue
    @AppStorage("appearance") private var appearance = AppAppearance.dark.rawValue
    @AppStorage("keepAwake") private var keepAwake = true
    @AppStorage("haptics") private var haptics = true

    @State private var showsUpgrade = false

    /// The web page that says what the app does with data (nothing leaves the phone).
    /// Nil would hide the link, so the app never shows one that goes nowhere.
    static let privacyPage: URL? = URL(string: "https://github.com/joea836/honest-measure-app/blob/main/docs/privacy.md")

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Units", selection: $system) {
                        Text("Feet and inches").tag(UnitSystem.imperial.rawValue)
                        Text("Metric").tag(UnitSystem.metric.rawValue)
                    }
                    Picker("Round fractions to", selection: $precision) {
                        ForEach(FractionPrecision.allCases, id: \.rawValue) { choice in
                            Text(verbatim: "1/\(choice.rawValue)″").tag(choice.rawValue)
                        }
                    }
                } header: {
                    Text("Measuring")
                } footer: {
                    Text("Answers always show in the other units as well, so there is nothing to convert.")
                }
                .listRowBackground(Theme.surface)

                Section {
                    Picker("Look", selection: $appearance) {
                        Text("Night").tag(AppAppearance.dark.rawValue)
                        Text("Daylight").tag(AppAppearance.light.rawValue)
                        Text("Match the phone").tag(AppAppearance.system.rawValue)
                    }
                    Toggle("Keep the screen awake", isOn: $keepAwake)
                    Toggle("Keys you can feel", isOn: $haptics)
                } header: {
                    Text("Screen")
                } footer: {
                    Text("Daylight is easier to read in full sun. Keeping the screen awake uses more battery.")
                }
                .listRowBackground(Theme.surface)

                Section {
                    if shop.isPro {
                        Label("Every job is unlocked. Thank you.", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Theme.text)
                            .accessibilityIdentifier("proOwned")
                    } else {
                        Button("Unlock every job") {
                            showsUpgrade = true
                        }
                        .accessibilityIdentifier("settingsUnlock")
                        Button("Restore purchase") {
                            Task { await shop.restore() }
                        }
                        .disabled(shop.isBusy)
                    }
                } header: {
                    Text("Purchase")
                } footer: {
                    if let notice = shop.notice {
                        Text(notice)
                    } else {
                        Text("One payment. No subscription and no account.")
                    }
                }
                .listRowBackground(Theme.surface)

                Section {
                    if let page = Self.privacyPage {
                        Link("Privacy", destination: page)
                    }
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                } footer: {
                    Text("Your calculations and jobs stay on this phone. Nothing is collected.")
                }
                .listRowBackground(Theme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ground.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityIdentifier("settingsDone")
                }
            }
            .sheet(isPresented: $showsUpgrade) {
                UpgradeSheet()
                    .appAppearance()
            }
        }
    }
}
