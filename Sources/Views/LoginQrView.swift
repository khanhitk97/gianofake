import SwiftUI

struct LoginQrView: View {
    @StateObject private var cloner = SessionClonerStore()

    @State private var uid = ""
    @State private var zpwSek = ""
    @State private var zpwEnk = ""
    @State private var zpwKt = ""
    @State private var cookieHeader = ""
    @State private var imei = ""
    @State private var computerName = "WIN-PC-TEST"
    @State private var userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) ZaloPC/26.10.11 Chrome/122.0.0.0 Electron/29.0.0 Safari/537.36"

    var body: some View {
        NavigationStack {
            Form {
                Section("Trạng thái phiên cục bộ") {
                    Text(cloner.statusMessage)
                        .font(.footnote)
                    if let s = cloner.activeSession {
                        Text("UID: \(s.uid.isEmpty ? "(trống)" : s.uid)")
                            .font(.caption.monospaced())
                        Text("Có zpw_sek: \(!s.zpwSek.isEmpty ? "Có" : "Không")")
                            .font(.caption.monospaced())
                    }
                }

                Section("Nhập tham số phiên (tự test)") {
                    TextField("uid", text: $uid)
                    TextField("zpw_sek", text: $zpwSek)
                    TextField("zpw_enk", text: $zpwEnk)
                    TextField("zpw_kt", text: $zpwKt)
                    TextField("Cookie / zpw_sek", text: $cookieHeader)
                    TextField("imei", text: $imei)
                    TextField("computer_name", text: $computerName)
                    TextField("User-Agent", text: $userAgent)
                }

                Section("Thao tác") {
                    Button("Lưu phiên cục bộ") {
                        cloner.importSession(
                            uid: uid,
                            zpwSek: zpwSek,
                            zpwEnk: zpwEnk,
                            zpwKt: zpwKt,
                            cookieHeader: cookieHeader,
                            imei: imei,
                            computerName: computerName,
                            userAgent: userAgent
                        )
                    }

                    Button("Xóa phiên cục bộ", role: .destructive) {
                        cloner.clearSession()
                    }
                }

                if cloner.activeSession != nil {
                    Section("JSON đang lưu") {
                        Text(cloner.exportSessionJsonString())
                            .font(.caption2.monospaced())
                            .textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("Phiên cục bộ")
        }
    }
}
