import SwiftUI

struct FirstRunSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0

    private struct Page {
        let icon: String
        let eyebrow: String
        let title: String
        let message: String
    }

    private let pages: [Page] = [
        Page(icon: "car.side.fill",
             eyebrow: "ARAÇ",
             title: "Tek bakışta araç",
             message: "Araç sekmesi durumu, hızlı kontrolleri, öncelikli başlıkları ve klimayı gösterir. Yakınlık, geofence, Bluetooth, efektler, şarj ücreti ve bildirimler sağ üstteki dişli → Ayarlar altında."),
        Page(icon: "checkmark.seal",
             eyebrow: "DURUM DİLİ",
             title: "Dürüst durum dili",
             message: "Güncel · Bekleniyor · Eski veri · Doğrulanamadı. \"Hazır\" yalnız araçtan gelen imzalı telemetriden gelir; komut onayı (ack) uygulandı anlamına gelmez."),
        Page(icon: "bolt.car.fill",
             eyebrow: "ENERJİ / BAKIM",
             title: "Enerji ve bakım ayrı",
             message: "Şarj, hedef ve geçmiş Enerji'de; 12 V, lastik ve servis Bakım'da. Widget ve saat aynı veriyi gösterir, kendi başına komut göndermez.")
    ]

    var body: some View {
        ZStack {
            DSColor.background.ignoresSafeArea()
            VStack(alignment: .leading, spacing: DSSpace.lg) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("TOQDAS KURULUM")
                            .font(ToggTheme.text(.micro, weight: .bold))
                            .foregroundStyle(DSColor.accent)
                            .tracking(1.6)
                        Text("Adım \(page + 1) / \(pages.count)")
                            .font(ToggTheme.text(.micro))
                            .foregroundStyle(DSColor.muted)
                    }
                    Spacer()
                    Button("Atla") { finish() }
                        .font(ToggTheme.text(.caption, weight: .bold))
                        .foregroundStyle(DSColor.muted)
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("onboarding.skip")
                }

                ProgressView(value: Double(page + 1), total: Double(pages.count))
                    .tint(DSColor.accent)

                Spacer(minLength: 0)

                VStack(alignment: .leading, spacing: DSSpace.md) {
                    ZStack {
                        RoundedRectangle(cornerRadius: DSRadius.card, style: .continuous)
                            .fill(DSColor.accentSoft)
                            .frame(width: 72, height: 72)
                        Image(systemName: pages[page].icon)
                            .font(ToggTheme.text(.display, weight: .semibold))
                            .foregroundStyle(DSColor.accent)
                    }
                    .accessibilityHidden(true)

                    Text(pages[page].eyebrow)
                        .font(ToggTheme.text(.micro, weight: .bold))
                        .foregroundStyle(DSColor.accent)
                        .tracking(1.2)
                    Text(pages[page].title)
                        .font(ToggTheme.text(.display, weight: .black))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(pages[page].message)
                        .font(ToggTheme.text(.body))
                        .foregroundStyle(DSColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(DSSpace.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .dsCard()

                Spacer(minLength: 0)

                Button {
                    if page + 1 < pages.count {
                        if reduceMotion { page += 1 } else { withAnimation(.easeInOut(duration: 0.2)) { page += 1 } }
                    } else {
                        finish()
                    }
                } label: {
                    Text(page + 1 < pages.count ? "Devam" : "Panele geç")
                }
                .buttonStyle(DSPrimaryButtonStyle())
                .accessibilityIdentifier("onboarding.continue")
            }
            .padding(DSSpace.lg)
        }
    }

    private func finish() { dismiss() }
}
