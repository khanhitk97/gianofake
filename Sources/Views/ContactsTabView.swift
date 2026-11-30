import SwiftUI

struct ContactsTabView: View {
    @EnvironmentObject private var store: LocalSessionStore

    var body: some View {
        NavigationStack {
            List(store.contacts) { contact in
                VStack(alignment: .leading, spacing: 2) {
                    Text(contact.name)
                        .font(.headline)
                    Text(contact.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Danh bạ")
        }
    }
}
