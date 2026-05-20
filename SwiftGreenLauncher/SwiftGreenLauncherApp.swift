import SwiftUI

@main
struct SwiftGreenLauncherApp: App {
    @StateObject private var appStore = AppStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appStore)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: true))
        .defaultSize(width: 900, height: 600)

        Settings {
            SettingsView()
                .environmentObject(appStore)
        }
    }
}
