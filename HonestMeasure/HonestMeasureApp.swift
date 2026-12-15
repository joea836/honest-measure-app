import SwiftUI
import UIKit

@main
struct HonestMeasureApp: App {
    @State private var model: AppModel
    @State private var shop: Shop

    init() {
        if AppLaunch.isUITesting {
            // Each test starts from the same place, whatever the last one left behind.
            for key in ["appearance", "precision", "keepAwake", "haptics"] {
                UserDefaults.standard.removeObject(forKey: key)
            }
            if UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["unitSystem"] == nil {
                UserDefaults.standard.set("imperial", forKey: "unitSystem")
            }
        }
        _model = State(initialValue: AppModel())
        _shop = State(initialValue: Shop())
        Self.styleBars()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(shop)
                .appAppearance()
        }
    }

    /// The tab bar and the bars at the top of screens, in the app's own colours and type.
    private static func styleBars() {
        let tabs = UITabBarAppearance()
        tabs.configureWithOpaqueBackground()
        tabs.backgroundColor = Theme.groundUI
        tabs.shadowColor = Theme.lineUI
        for layout in [tabs.stackedLayoutAppearance, tabs.inlineLayoutAppearance, tabs.compactInlineLayoutAppearance] {
            layout.normal.iconColor = Theme.mutedUI
            layout.normal.titleTextAttributes = [.foregroundColor: Theme.mutedUI]
            layout.selected.iconColor = Theme.accentInkUI
            layout.selected.titleTextAttributes = [.foregroundColor: Theme.accentInkUI]
        }
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs

        let bar = UINavigationBarAppearance()
        bar.configureWithOpaqueBackground()
        bar.backgroundColor = Theme.groundUI
        bar.shadowColor = .clear
        bar.titleTextAttributes = [.foregroundColor: Theme.textUI]
        bar.largeTitleTextAttributes = [.foregroundColor: Theme.textUI]
        if Theme.hasBarlow {
            if let large = UIFont(name: "BarlowCondensed-Bold", size: 40) {
                bar.largeTitleTextAttributes[.font] = large
            }
            if let small = UIFont(name: "BarlowCondensed-SemiBold", size: 21) {
                bar.titleTextAttributes[.font] = small
            }
        }
        UINavigationBar.appearance().standardAppearance = bar
        UINavigationBar.appearance().scrollEdgeAppearance = bar
        UINavigationBar.appearance().compactAppearance = bar
    }
}
