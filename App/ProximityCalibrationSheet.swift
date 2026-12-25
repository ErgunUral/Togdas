import SwiftUI

/// Yakınlık otomasyonu kalibrasyon rehberi.
///
/// Ölçüm mantığını değiştirmez; yalnızca kullanıcıya canlı RSSI, adım durumu ve
/// ölçüm ipuçlarını gösterir. Ölçümler `DashboardView` üzerinden alınır.
struct ProximityCalibrationSheet: View {
    let vin: String
    let currentRSSI: Int?
    let rssiAge: TimeInterval?
    let bleReady: Bool
    let nearSample: Int?
    let farSample: Int?
    let calibrationValid: Bool
    let profile: ProximityProfile
    let onCaptureNear: () -> Void
    let onCaptureFar: () -> Void
    let onReset: () -> Void

    @Environment(\.dismiss) private var dismiss

    private var isRSSIFresh: Bool {
        guard let rssiAge else { return false }
        return rssiAge < 15
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    liveSignalCard
                    stepsCard
                    tipsCard
                    if calibrationValid {
                        thresholdsCard
                    }
                    Text("Kalibrasyon telefon modeline ve kılıfa göre değişir. Telefonu her ölçümde aynı yerde (ör. ön cep) tutun.")
                        .font(.footnote)
                        .foregroundStyle(DSColor.muted)
                }
                .padding(20)
            }
            .background(DSColor.background.ignoresSafeArea())
            .navigationTitle("Yakınlık Kalibrasyonu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bitti") { dismiss() }
                }
            }
        }
    }

    private var liveSignalCard: some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            SectionHeader(title: "Canlı sinyal", subtitle: "BLE RSSI")

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(currentRSSI.map { "\($0)" } ?? "—")
                    .font(ToggTheme.text(.display, weight: .black))
                    .foregroundStyle(isRSSIFresh ? DSColor.accent : DSColor.muted)
                Text("dBm")
                    .font(ToggTheme.text(.caption, weight: .semibold))
                    .foregroundStyle(DSColor.muted)
                Spacer()
                signalBadge
            }

            Text(signalDescription)
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)

            if !bleReady {
                Text("Araç bağlantısı hazır değil. Ölçüm için BLE bağlantısının READY olması gerekir.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.warning)
            } else if !isRSSIFresh {
                Text("Sinyal ölçümü eski. Araç uyanıkken birkaç saniye bekleyin.")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.warning)
            }
        }
        .padding(DSSpace.md)
        .dsCard()
    }

    private var signalBadge: some View {
        let text: String
        let color: Color
        if !isRSSIFresh {
            text = "Veri yok"
            color = DSColor.muted
        } else if let currentRSSI, currentRSSI >= -60 {
            text = "Çok yakın"
            color = DSColor.positive
        } else if let currentRSSI, currentRSSI >= -72 {
            text = "Yakın"
            color = DSColor.accent
        } else if let currentRSSI, currentRSSI >= -85 {
            text = "Orta"
            color = DSColor.warning
        } else {
            text = "Uzak"
            color = DSColor.muted
        }
        return Text(text)
            .font(ToggTheme.text(.micro, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(Capsule().fill(color.opacity(0.16)))
    }

    private var signalDescription: String {
        guard isRSSIFresh, currentRSSI != nil else { return "Sinyal gücü okunamıyor." }
        if let nearSample, let farSample, let current = currentRSSI {
            if current >= nearSample {
                return "Araç yanındayken alınan ölçüme yakın."
            }
            if current <= farSample {
                return "Uzakta alınan ölçüme yakın."
            }
            return "Ölçülen yakın ve uzak değerler arasında."
        }
        return "RSSI değeri negatiftir; 0'a yaklaştıkça sinyal güçlenir."
    }

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            SectionHeader(title: "Adımlar", subtitle: "Ölçüm için araç yakınında BLE READY gerekir")

            step(
                number: 1,
                title: "Araç yanında ölç",
                detail: "Telefonu cebinizde tutun, araç kapısının yanında durun ve 2 saniye bekleyip ölçün.",
                done: nearSample != nil,
                actionTitle: nearSample == nil ? "Yakında ölç" : "Yeniden ölç",
                action: onCaptureNear
            )
            step(
                number: 2,
                title: "Araçtan uzakta ölç",
                detail: "Aynı yönde 3–5 metre uzaklaşın, dönmeyin ve 2 saniye bekleyip ölçün.",
                done: farSample != nil,
                actionTitle: farSample == nil ? "Uzakta ölç" : "Yeniden ölç",
                action: onCaptureFar
            )
            step(
                number: 3,
                title: "Farkı doğrula",
                detail: "İki ölçüm arasında en az 14 dB fark olmalı. Fark küçükse telefon konumunu değiştirip tekrar ölçün.",
                done: calibrationValid,
                actionTitle: nil,
                action: nil
            )

            if nearSample != nil || farSample != nil {
                Button("Ölçümleri sıfırla", role: .destructive, action: onReset)
                    .font(ToggTheme.text(.caption))
            }
        }
        .padding(DSSpace.md)
        .dsCard()
    }

    private func step(
        number: Int,
        title: String,
        detail: String,
        done: Bool,
        actionTitle: String?,
        action: (() -> Void)?
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(done ? DSColor.positive : DSColor.outline.opacity(0.35))
                    .frame(width: 26, height: 26)
                if done {
                    Image(systemName: "checkmark")
                        .font(ToggTheme.text(.caption, weight: .bold))
                        .foregroundStyle(.black)
                } else {
                    Text("\(number)")
                        .font(ToggTheme.text(.caption, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(ToggTheme.text(.body, weight: .semibold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if let actionTitle, let action {
                    Button(actionTitle, action: action)
                        .font(ToggTheme.text(.micro, weight: .semibold))
                        .buttonStyle(.bordered)
                        .tint(DSColor.accent)
                        .disabled(!bleReady || !isRSSIFresh)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: DSSpace.xs) {
            SectionHeader(title: "Nelere dikkat etmeli")
            tip("Ölçüm sırasında telefonu elinizde sallamayın; vücut sinyali keser.")
            tip("Araç uyurken RSSI okunamaz; ölçümden önce bağlantının READY olması gerekir.")
            tip("Kılıf, el ve araç gövdesi 5–10 dB fark yaratabilir. Aynı koşullarda ölçün.")
            tip("Eşikler otomatik hesaplanır; profili değiştirerek tepki hızını ayarlayabilirsiniz.")
        }
        .padding(DSSpace.md)
        .dsCard()
    }

    private func tip(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle")
                .font(ToggTheme.text(.caption))
                .foregroundStyle(DSColor.accent)
            Text(text)
                .font(ToggTheme.text(.micro))
                .foregroundStyle(DSColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var thresholdsCard: some View {
        VStack(alignment: .leading, spacing: DSSpace.xs) {
            SectionHeader(title: "Hesaplanan eşikler")
            if let nearSample, let farSample {
                Text("Yakın \(nearSample) dBm · Uzak \(farSample) dBm")
                    .font(ToggTheme.text(.body, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white)
                Text("Profil: \(profile.title)")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(DSColor.surfaceVariant))
    }
}
