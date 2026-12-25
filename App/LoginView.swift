import SwiftUI

struct LoginView: View {
    @ObservedObject var model: GarageModel

    var body: some View {
        ZStack {
            DSColor.background.ignoresSafeArea()
            LinearGradient(colors: [DSColor.accent.opacity(0.10), .clear, .clear],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: DSSpace.lg) {
                Spacer(minLength: 30)

                VStack(alignment: .leading, spacing: DSSpace.xs) {
                    Text("TOQDAS")
                        .font(ToggTheme.text(.micro, weight: .bold))
                        .foregroundStyle(DSColor.accent)
                        .tracking(3)

                    Text("SÜRÜŞ\nKOKPİTİ")
                        .font(ToggTheme.text(.display, weight: .black))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Araç durumu, şarj ve dijital anahtar. Tek panel.")
                        .font(ToggTheme.text(.body))
                        .foregroundStyle(DSColor.muted)
                }

                HStack(spacing: DSSpace.sm) {
                    cockpitBadge("Togg ID", icon: "person.badge.key.fill")
                    cockpitBadge("Doğrulanan veri", icon: "checkmark.shield")
                }

                VStack(alignment: .leading, spacing: DSSpace.sm) {
                    HStack {
                        Text("SİSTEM DURUMU")
                            .font(ToggTheme.text(.micro, weight: .bold))
                            .foregroundStyle(DSColor.muted)
                            .tracking(1.2)
                        Spacer()
                        StatusPill(status: .offline, detail: "Oturum yok")
                    }
                    Divider().overlay(DSColor.outline.opacity(0.5))
                    DataRow(label: "Giriş", value: "Gerekli")
                    DataRow(label: "Komutlar", value: "Onaylı", detail: "Ack = uygulandı değil")
                    DataRow(label: "Veri", value: "İmzalı telemetri", detail: "Eksik değer —")
                }
                .padding(DSSpace.md)
                .dsCard()

                if let facingError = model.facingError {
                    ErrorBanner(error: facingError,
                                onRetry: { Task { await model.refresh() } },
                                onDismiss: { model.facingError = nil })
                }

                Spacer()

                Button {
                    Task { await model.login() }
                } label: {
                    HStack(spacing: DSSpace.xs) {
                        if model.busy { ProgressView().tint(.black) } else { Image(systemName: "arrow.right.circle.fill") }
                        Text(model.busy ? "Bağlanıyor…" : "Togg ID ile giriş yap")
                    }
                }
                .buttonStyle(DSPrimaryButtonStyle())
                .disabled(model.busy)
                .accessibilityIdentifier("login.toggButton")

                Text("Üretim servisleri kullanılır. Reklam ve izleme yok.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .frame(maxWidth: .infinity)
            }
            .padding(DSSpace.lg)
        }
    }

    private func cockpitBadge(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(ToggTheme.text(.caption, weight: .semibold))
            Text(title).font(ToggTheme.text(.micro, weight: .semibold))
        }
        .foregroundStyle(DSColor.accent)
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(Capsule().fill(DSColor.accentSoft))
        .overlay(Capsule().stroke(DSColor.accent.opacity(0.25), lineWidth: 1))
    }
}
