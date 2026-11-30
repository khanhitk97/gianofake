import SwiftUI

struct MessagesTabView: View {
    @EnvironmentObject private var store: LocalSessionStore

    var body: some View {
        NavigationStack {
            List(store.threads) { thread in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(thread.title)
                            .font(.headline)
                        Spacer()
                        Text(thread.timeLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(thread.lastMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Tin nhắn")
        }
    }
}
