import SwiftUI
import CoreImage.CIFilterBuiltins

struct LoginQrView: View {
    @EnvironmentObject private var store: LocalSessionStore
    @StateObject private var cloner = SessionClonerStore()

    @State private var uid = ""
    @State private var zpwSek = ""
    @State private var zpwEnk = ""
    @State private var zpwKt = ""
    @State private var cookieHeader = ""
    @State private var imei = ""
    @State private var computerName = "WIN-PC-TEST"
    @State private var userAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) ZaloPC/26.10.11 Chrome/122.0.0.0 Electron/29.0.0 Safari/537.36"

    private let context = CIContext()
    private let filter = CIFilter.qrCodeGenerator()

    var body: some View {
        NavigationStack {
            Form {
                Section("Mã QR đăng nhập (Hiển thị cục bộ)") {
                    if let session = store.session {
                        VStack(spacing: 12) {
                            Text("Trạng thái: \(session.status)")
                                .font(.subheadline.bold())

                            if let qrImage = makeQrImage(from: session.qrToken) {
                                Image(uiImage: qrImage)
                                    .interpolation(.none)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 200, height: 200)
                                    .padding(10)
                                    .background(Color.white)
                                    .cornerRadius(12)
                            }

                            Text(session.qrToken)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)

                            HStack(spacing: 12) {
                                Button("Tạo QR mới") {
                                    store.generateNewQrSession()
                                }
                                .buttonStyle(.borderedProminent)

                                Button("Xác nhận cục bộ") {
                                    store.markAuthenticatedLocal()
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                    } else {
                        Button("Tạo mã QR hiển thị") {
                            store.generateNewQrSession()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }

                Section("Trạng thái phiên sao chép") {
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
                        store.clearSession()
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
            .navigationTitle("QR & Phiên cục bộ")
            .onAppear {
                if store.session == nil {
                    store.generateNewQrSession()
                }
            }
        }
    }

    private func makeQrImage(from string: String) -> UIImage? {
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let outputImage = filter.outputImage,
              let cgImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
