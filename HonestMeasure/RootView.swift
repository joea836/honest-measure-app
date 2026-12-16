import SwiftUI
import UIKit

/// The three tabs. Settings sit behind one button on the calculator.
struct RootView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("keepAwake") private var keepAwake = true
    @AppStorage("unitSystem") private var unitSystem = ""
    @AppStorage("precision") private var precision = 0
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        if AppLaunch.previewsWidget {
            WidgetGallery()
        } else {
            tabs
        }
    }

    private var tabs: some View {
        @Bindable var model = model
        return TabView(selection: $model.tab) {
            CalculatorScreen()
                .tabItem { Label("Calculator", systemImage: "plus.forwardslash.minus") }
                .tag(AppTab.calculator)
            JobsScreen()
                .tabItem { Label("Jobs", systemImage: "ruler") }
                .tag(AppTab.jobs)
            TapeScreen()
                .tabItem { Label("Tape", systemImage: "scroll") }
                .tag(AppTab.tape)
        }
        .background(Theme.ground.ignoresSafeArea())
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = keepAwake
        }
        .onChange(of: keepAwake) { _, awake in
            UIApplication.shared.isIdleTimerDisabled = awake
        }
        .onOpenURL { url in
            model.open(url)
        }
        // The widget writes measures the same way as the app, so it hears about a change of units.
        .onChange(of: unitSystem) { model.updateWidget() }
        .onChange(of: precision) { model.updateWidget() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.updateWidget() }
        }
    }
}
