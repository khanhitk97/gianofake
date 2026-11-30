import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: LocalSessionStore

    var body: some View {
        TabView {
            LoginQrView()
                .tabItem {
                    Label("QR / Phiên", systemImage: "qrcode")
                }

            MessagesTabView()
                .tabItem {
                    Label("Tin nhắn", systemImage: "message")
                }

            ContactsTabView()
                .tabItem {
                    Label("Danh bạ", systemImage: "person.2")
                }
        }
    }
}
