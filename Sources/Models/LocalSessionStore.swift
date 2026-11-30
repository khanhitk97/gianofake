import Foundation

struct LocalSession: Codable {
    var sessionId: String
    var qrToken: String
    var status: String
    var updatedAt: Date
}

struct MockChatThread: Identifiable, Codable {
    let id: UUID
    let title: String
    let lastMessage: String
    let timeLabel: String
}

struct MockContact: Identifiable, Codable {
    let id: UUID
    let name: String
    let subtitle: String
}

@MainActor
final class LocalSessionStore: ObservableObject {
    @Published var session: LocalSession?
    @Published var threads: [MockChatThread] = []
    @Published var contacts: [MockContact] = []

    private let sessionFileURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.sessionFileURL = docs.appendingPathComponent("local_session.json")
        loadSession()
        seedLocalSamples()
    }

    func generateNewQrSession() {
        let qrCode = "LOCAL-QR-\(UUID().uuidString.prefix(8))"
        let pending = LocalSession(
            sessionId: UUID().uuidString,
            qrToken: qrCode,
            status: "waiting_scan",
            updatedAt: Date()
        )
        self.session = pending
        saveSession()
    }

    func markAuthenticatedLocal() {
        guard var current = session else { return }
        current.status = "authenticated_local"
        current.updatedAt = Date()
        self.session = current
        saveSession()
    }

    func clearSession() {
        self.session = nil
        try? FileManager.default.removeItem(at: sessionFileURL)
    }

    private func saveSession() {
        guard let session else { return }
        if let data = try? JSONEncoder().encode(session) {
            try? data.write(to: sessionFileURL, options: .atomic)
        }
    }

    private func loadSession() {
        guard let data = try? Data(contentsOf: sessionFileURL),
              let decoded = try? JSONDecoder().decode(LocalSession.self, from: data) else {
            return
        }
        self.session = decoded
    }

    private func seedLocalSamples() {
        threads = [
            MockChatThread(id: UUID(), title: "Ghi chú cá nhân", lastMessage: "Khung iOS cục bộ đã chạy thử.", timeLabel: "Vừa xong"),
            MockChatThread(id: UUID(), title: "Danh sách việc cần làm", lastMessage: "Kiểm tra build IPA & ký sideload.", timeLabel: "Hôm nay")
        ]
        contacts = [
            MockContact(id: UUID(), name: "Mục lưu trữ nội bộ", subtitle: "Chỉ lưu cục bộ trên thiết bị"),
            MockContact(id: UUID(), name: "Kênh thử nghiệm", subtitle: "Chưa kết nối máy chủ ngoài")
        ]
    }
}
