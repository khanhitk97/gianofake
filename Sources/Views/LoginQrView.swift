import SwiftUI
import WebKit

struct LoginQrView: View {
    @EnvironmentObject private var store: LocalSessionStore
    @StateObject private var cloner = SessionClonerStore()
    @StateObject private var qrBridge = ZaloWebQrBridge()

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()

            // WebView chạy ngầm tải luồng QR của chat.zalo.me
            HiddenZaloWebView(bridge: qrBridge)
                .frame(width: 1, height: 1)
                .opacity(0.01)

            VStack(spacing: 0) {
                // Header xanh giống giao diện mẫu
                VStack(spacing: 10) {
                    Text("PersonalChat")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.white)

                    Text("Giữ kết nối, ở mọi nơi")
                        .font(.title3.bold())
                        .foregroundColor(.white)

                    Text("Tin nhắn và bạn bè, ngay trên iPhone\ncủa bạn.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 24)
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.0, green: 0.45, blue: 0.98), Color(red: 0.05, green: 0.60, blue: 1.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                // Thẻ đen bo góc chứa mã QR
                VStack(spacing: 16) {
                    Text("Đăng nhập bằng mã QR")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                        .padding(.top, 24)

                    Text("Mở Zalo trên điện thoại đang đăng nhập\nđể quét mã và xác nhận.")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)

                    // Khung QR nền trắng
                    ZStack {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color.white)
                            .frame(width: 230, height: 230)

                        if let qrImage = qrBridge.qrImage {
                            Image(uiImage: qrImage)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 205, height: 205)
                        } else {
                            VStack(spacing: 10) {
                                ProgressView()
                                    .tint(.blue)
                                Text("Đang lấy mã QR...")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .padding(.vertical, 6)

                    HStack(spacing: 8) {
                        ProgressView()
                            .tint(.blue)
                            .scaleEffect(0.85)
                        Text(qrBridge.statusText)
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }

                    Button("Tạo lại mã QR") {
                        qrBridge.reloadQr()
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(Color(red: 0.2, green: 0.6, blue: 1.0))
                    .padding(.top, 4)

                    if let captured = qrBridge.capturedSession {
                        Text("Đã bắt được zpw_sek (\(captured.zpwSek.prefix(12))...)")
                            .font(.caption.monospaced())
                            .foregroundColor(.green)
                    }

                    Spacer()
                }
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
                .cornerRadius(24)
                .offset(y: -16)
            }
        }
        .onChange(of: qrBridge.capturedSession?.zpwSek) { _ in
            if let s = qrBridge.capturedSession {
                cloner.importSession(
                    uid: s.uid,
                    zpwSek: s.zpwSek,
                    zpwEnk: s.zpwEnk,
                    zpwKt: s.zpwKt,
                    cookieHeader: s.cookieHeader,
                    imei: s.imei,
                    computerName: s.computerName,
                    userAgent: s.userAgent
                )
            }
        }
    }
}

@MainActor
final class ZaloWebQrBridge: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var qrImage: UIImage?
    @Published var statusText: String = "Đang kết nối máy chủ QR..."
    @Published var capturedSession: ImportedSessionPayload?

    weak var webView: WKWebView?
    private var pollTimer: Timer?

    func attach(webView: WKWebView) {
        self.webView = webView
        reloadQr()
    }

    func reloadQr() {
        qrImage = nil
        statusText = "Đang tải mã QR mới..."
        guard let url = URL(string: "https://chat.zalo.me/") else { return }
        var req = URLRequest(url: url)
        req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        webView?.load(req)
        startPolling()
    }

    private func startPolling() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.inspectDomAndCookies()
            }
        }
    }

    private func inspectDomAndCookies() {
        guard let webView else { return }

        // 1. Trích xuất ảnh QR base64 từ DOM của chat.zalo.me
        let js = """
        (function() {
            const imgs = Array.from(document.querySelectorAll('img'));
            const qr = imgs.find(i => i.src && i.src.startsWith('data:image/png;base64,') && i.width >= 150);
            if (qr) return qr.src;
            const canvas = document.querySelector('canvas');
            if (canvas && canvas.width >= 150) return canvas.toDataURL('image/png');
            return null;
        })();
        """

        webView.evaluateJavaScript(js) { [weak self] result, _ in
            guard let self, let dataUrl = result as? String,
                  let commaIdx = dataUrl.firstIndex(of: ",") else { return }
            let base64Str = String(dataUrl[dataUrl.index(after: commaIdx)...])
            if let data = Data(base64Encoded: base64Str), let img = UIImage(data: data) {
                self.qrImage = img
                self.statusText = "Dùng Zalo trên điện thoại chính để quét mã này"
            }
        }

        // 2. Kiểm tra cookie zpw_sek ngay khi quét & xác nhận thành công
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self else { return }
            let zaloCookies = cookies.filter { $0.domain.contains("zalo") }
            if let sekCookie = zaloCookies.first(where: { $0.name == "zpw_sek" && !$0.value.isEmpty }) {
                let cookieHeader = zaloCookies.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
                Task { @MainActor in
                    self.statusText = "Đăng nhập thành công! Đã lưu phiên cục bộ."
                    self.pollTimer?.invalidate()
                    self.capturedSession = ImportedSessionPayload(
                        uid: "",
                        zpwSek: sekCookie.value,
                        zpwEnk: "",
                        zpwKt: "",
                        cookieHeader: cookieHeader,
                        imei: UUID().uuidString,
                        computerName: "PersonalChat-iPhone",
                        userAgent: "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15",
                        importedAt: Date()
                    )
                }
            }
        }
    }
}

struct HiddenZaloWebView: UIViewRepresentable {
    @ObservedObject var bridge: ZaloWebQrBridge

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        // Dùng nonPersistent để không lưu cache/lịch sử web thừa trên máy
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        webView.navigationDelegate = bridge
        bridge.attach(webView: webView)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
