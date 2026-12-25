import SwiftUI

/// Merkezi hata gösterimi: başlık, açıklama, öneri ve isteğe bağlı "Tekrar dene".
struct ErrorBanner: View {
    let error: UserFacingError
    var onRetry: (() -> Void)?
    var onDismiss: (() -> Void)?

    @State private var showDetail = false

    private var accent: Color {
        switch error.kind {
        case .network, .server, .vehicleAsleep: return DSColor.warning
        case .authentication, .permission, .certificate: return DSColor.negative
        case .bleNotReady: return DSColor.accent
        case .cancelled, .unknown: return DSColor.muted
        }
    }

    private var icon: String {
        switch error.kind {
        case .network: return "wifi.exclamationmark"
        case .authentication: return "person.crop.circle.badge.exclamationmark"
        case .certificate: return "key.slash"
        case .vehicleAsleep: return "car.side.rear.open"
        case .bleNotReady: return "dot.radiowaves.left.and.right"
        case .permission: return "hand.raised.slash"
        case .server: return "exclamationmark.icloud"
        case .cancelled: return "xmark.circle"
        case .unknown: return "exclamationmark.triangle"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: icon)
                    .font(ToggTheme.text(.headline))
                    .foregroundStyle(accent)
                VStack(alignment: .leading, spacing: 3) {
                    Text(error.title)
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.white)
                    Text(error.message)
                        .font(ToggTheme.text(.caption))
                        .foregroundStyle(DSColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if let onDismiss {
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(ToggTheme.text(.caption, weight: .bold))
                            .foregroundStyle(DSColor.muted)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Hatayı kapat")
                }
            }

            if let recovery = error.recovery {
                Text(recovery)
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                if error.isRetryable, let onRetry {
                    Button("Tekrar dene", action: onRetry)
                        .font(ToggTheme.text(.caption, weight: .semibold))
                        .buttonStyle(.bordered)
                        .tint(accent)
                }
                if error.technicalDetail != nil {
                    Button(showDetail ? "Ayrıntıyı gizle" : "Ayrıntı") {
                        showDetail.toggle()
                    }
                    .font(ToggTheme.text(.micro))
                    .buttonStyle(.plain)
                    .foregroundStyle(DSColor.muted)
                }
            }

            if showDetail, let detail = error.technicalDetail {
                Text(detail)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(DSColor.muted)
                    .textSelection(.enabled)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(accent.opacity(0.12)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(accent.opacity(0.3), lineWidth: 1))
        .accessibilityElement(children: .contain)
    }
}
