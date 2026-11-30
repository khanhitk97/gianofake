import SwiftUI

@main
struct PersonalChatShellApp: App {
    @StateObject private var store = LocalSessionStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
        }
    }
}
