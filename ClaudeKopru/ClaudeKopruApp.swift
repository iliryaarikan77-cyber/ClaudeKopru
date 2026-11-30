import SwiftUI

@main
struct ClaudeKopruApp: App {
    @StateObject private var bridge = Bridge()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(bridge)
                .onAppear { bridge.start() }
        }
    }
}
