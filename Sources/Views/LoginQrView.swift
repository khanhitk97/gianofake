import SwiftUI
import CoreImage.CIFilterBuiltins

struct LoginQrView: View {
    @EnvironmentObject private var store: LocalSessionStore
    private let context = CIContext()
    private let filter = CIFilter.qrCodeGenerator()

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                if let session = store.session {
                    Text("Trạng thái: \(session.status)")
                        .font(.headline)

                    if let qrImage = makeQrImage(from: session.qrToken) {
                        Image(uiImage: qrImage)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 200, height: 200)
                            .padding(8)
                            .background(Color.white)
                            .cornerRadius(12)
                    }

                    Text("Token cục bộ: \(session.qrToken)")
                        .font(.footnote.monospaced())
                        .foregroundStyle(.secondary)

                    HStack(spacing: 12) {
                        Button("Tạo mã QR mới") {
                            store.generateNewQrSession()
                        }
                        .buttonStyle(.borderedProminent)

                        Button("Xác nhận cục bộ") {
                            store.markAuthenticatedLocal()
                        }
                        .buttonStyle(.bordered)
                    }

                    Button("Xóa phiên cục bộ", role: .destructive) {
                        store.clearSession()
                    }
                    .font(.footnote)
                } else {
                    Text("Chưa có phiên cục bộ nào")
                        .font(.headline)

                    Button("Khởi tạo phiên & mã QR") {
                        store.generateNewQrSession()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .navigationTitle("Phiên & Mã QR")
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
