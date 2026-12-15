import SwiftUI
import UIKit

/// The three tabs. Settings sit behind one button on the calculator.
struct RootView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("keepAwake") private var keepAwake = true

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.tab) {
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
    }
}
