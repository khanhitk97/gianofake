import Foundation

struct ImportedSessionPayload: Codable {
    var uid: String
    var zpwSek: String
    var zpwEnk: String
    var zpwKt: String
    var cookieHeader: String
    var imei: String
    var computerName: String
    var userAgent: String
    var importedAt: Date
}

@MainActor
final class SessionClonerStore: ObservableObject {
    @Published var activeSession: ImportedSessionPayload?
    @Published var statusMessage: String = "Chưa nạp phiên nào"

    private let fileURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.fileURL = docs.appendingPathComponent("cloned_session.json")
        loadFromDisk()
    }

    func importSession(
        uid: String,
        zpwSek: String,
        zpwEnk: String,
        zpwKt: String,
        cookieHeader: String,
        imei: String,
        computerName: String,
        userAgent: String
    ) {
        let payload = ImportedSessionPayload(
            uid: uid.trimmingCharacters(in: .whitespacesAndNewlines),
            zpwSek: zpwSek.trimmingCharacters(in: .whitespacesAndNewlines),
            zpwEnk: zpwEnk.trimmingCharacters(in: .whitespacesAndNewlines),
            zpwKt: zpwKt.trimmingCharacters(in: .whitespacesAndNewlines),
            cookieHeader: cookieHeader.trimmingCharacters(in: .whitespacesAndNewlines),
            imei: imei.trimmingCharacters(in: .whitespacesAndNewlines),
            computerName: computerName.trimmingCharacters(in: .whitespacesAndNewlines),
            userAgent: userAgent.trimmingCharacters(in: .whitespacesAndNewlines),
            importedAt: Date()
        )

        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(payload)
            try data.write(to: fileURL, options: .atomic)
            self.activeSession = payload
            self.statusMessage = "Đã lưu phiên cục bộ vào cloned_session.json"
        } catch {
            self.statusMessage = "Lỗi lưu phiên: \(error.localizedDescription)"
        }
    }

    func exportSessionJsonString() -> String {
        guard let activeSession else { return "{}" }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(activeSession),
              let str = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return str
    }

    func clearSession() {
        self.activeSession = nil
        try? FileManager.default.removeItem(at: fileURL)
        self.statusMessage = "Đã xóa phiên cục bộ"
    }

    private func loadFromDisk() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode(ImportedSessionPayload.self, from: data) {
            self.activeSession = decoded
            self.statusMessage = "Đã tải phiên từ cloned_session.json"
        }
    }
}
