// Araç sağlığı kartı (12 V, lastikler, iç sıcaklık, uyarılar)
// DashboardView'dan ayrıldı (2026-11-12) — yalnız taşıma; davranış değişikliği yok.

import SwiftUI

// MARK: - Sağlık

struct VehicleHealthCard: View {
    let auxiliaryBattery: Double?
    /// "Son 3 gün (12 V): %72 · %74 · —" satırı; kayıt yoksa nil.
    let auxiliaryTrend: AuxiliaryBatteryTrend?
    /// Son 30 günün 12 V değerleri, eski → yeni; eksik gün nil. Boşsa aylık grafik gizlenir.
    var auxiliaryMonth: [Double?] = []
    let tires: [TireReading]
    let insideTemperature: Double?
    let brakeWarning: Bool?
    let engineWarning: Bool?
    let driveMode: String?
    let chargingState: String
    let updatedAt: Date?

    @State private var showTireSettings = false
    /// Reduce Motion: lastik ayarı genişleme animasyonunu kapatır (U3).
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tireLowThreshold = TirePressurePolicy.default.lowThresholdPSI

    private var tirePressureAvailable: Bool {
        tires.contains { $0.pressurePSI != nil }
    }

    private var auxiliaryTint: Color {
        guard let assessment = AuxiliaryBatteryPolicy.assess(auxiliaryBattery) else {
            return auxiliaryBattery == nil ? DSColor.muted : DSColor.positive
        }
        return assessment.severity == .critical ? DSColor.negative : DSColor.warning
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            // 12 V akü düşükse belirgin uyarı bandı.
            // Kural: AuxiliaryBatteryPolicy.assess; eksik veri asla uyarıya
            // dönüştürülmez ("—" gösteriminde kalır).
            if let batteryAlert = AuxiliaryBatteryPolicy.assess(auxiliaryBattery) {
                batteryAlertBanner(batteryAlert)
            }

            SectionHeader(
                title: "Araç sağlığı",
                subtitle: updatedAt.map { "Son veri \($0.formatted(date: .omitted, time: .shortened))" } ?? "Canlı veri bekleniyor"
            )

            GaugeBar(
                label: "12 V akü",
                valueText: auxiliaryBattery.flatMap { AuxiliaryBatteryPolicy.percentText($0) } ?? "—",
                progress: auxiliaryBattery.map { $0 / 100.0 },
                tint: auxiliaryTint,
                detail: auxiliaryBattery == nil ? "Veri bekleniyor" : nil
            )

            VStack(alignment: .leading, spacing: DSSpace.xs) {
                HStack {
                    Text("Lastik basınçları (TPMS)")
                        .font(ToggTheme.text(.body, weight: .semibold)).foregroundStyle(.white)
                    Spacer()
                    Button {
                        withAnimation(reduceMotion ? nil : .snappy) { showTireSettings.toggle() }
                    } label: {
                        Label("Eşik", systemImage: "slider.horizontal.3")
                            .font(ToggTheme.text(.micro, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(DSColor.accent)
                    // Denetim bulgusu: "Eşik" hedefi 44 pt'den küçüktü.
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                }
                HStack(spacing: 10) {
                    tireBox(.frontLeft)
                    tireBox(.frontRight)
                    tireBox(.rearLeft)
                    tireBox(.rearRight)
                }
                if showTireSettings {
                    tireThresholdEditor
                } else {
                    Text(tireThresholdSummary)
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                }
                if !tirePressureAvailable {
                    Text("Lastik basıncı verisi şu an gelmiyor. Araç uyanıkken tekrar deneyin; eksik değer 0 PSI olarak gösterilmez.")
                        .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.warning)
                }
            }

            HStack(spacing: 12) {
                statBox(title: "12 V Akü", value: auxiliaryBattery.flatMap { AuxiliaryBatteryPolicy.percentText($0) } ?? "—",
                        icon: "battery.75percent", color: DSColor.accent)
                statBox(title: "Şarj Durumu", value: chargingState,
                        icon: "bolt.circle", color: DSColor.info)
            }

            if let auxiliaryTrend {
                auxiliaryTrendSection(auxiliaryTrend)
            }

            if auxiliaryMonth.contains(where: { $0 != nil }) {
                auxiliaryMonthSection(auxiliaryMonth)
            }

            HStack(spacing: 12) {
                statBox(title: "İç Sıcaklık",
                        value: insideTemperature.map { "\(Int($0.rounded()))°C" } ?? "—",
                        icon: "thermometer.medium", color: DSColor.warning)
                statBox(title: "Sürüş Modu", value: driveMode ?? "—",
                        icon: "steeringwheel", color: DSColor.accent)
            }

            if brakeWarning != nil || engineWarning != nil {
                HStack(spacing: 12) {
                    warningBox(title: "Fren Uyarısı", warning: brakeWarning)
                    warningBox(title: "Motor Uyarısı", warning: engineWarning)
                }
            }

            Text("Lastik basınç/sıcaklıkları, 12 V akü, şarj durumu, iç sıcaklık, sürüş modu ve fren/motor uyarıları VehicleInfo API'sinden gösterilir. Lastik basıncı kPa'dan PSI'ye çevrilir; uyarı alanları yalnızca API'de dolu geldiğinde gösterilir. Batarya, menzil, kilometre ve dış sıcaklık üst araç kartındadır.")
                .font(.caption2).foregroundStyle(DSColor.muted)
        }
        .padding(20)
        .dsCard()
    }

    private var tireThresholdSummary: String {
        let policy = TirePressureSettings().policy
        return "Uyarı eşiği \(Int(policy.lowThresholdPSI.rounded())) PSI · kritik \(Int(policy.criticalThresholdPSI.rounded())) PSI"
    }

    private var tireThresholdEditor: some View {
        let policy = TirePressureSettings().policy
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Uyarı eşiği").font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                Spacer()
                Text("\(Int(tireLowThreshold.rounded())) PSI")
                    .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(DSColor.accent)
            }
            Slider(
                value: $tireLowThreshold,
                in: TirePressurePolicy.minimumAllowedThreshold...TirePressurePolicy.maximumAllowedThreshold,
                step: 1
            ) { editing in
                if !editing { saveTireThreshold() }
            }
            .tint(DSColor.accent)
            Text("Kritik eşik otomatik olarak \(Int(max(TirePressurePolicy.minimumAllowedThreshold, tireLowThreshold - 4).rounded())) PSI olur. Değerler PSI'dır.")
                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
            Button("Varsayılana dön (\(Int(TirePressurePolicy.default.lowThresholdPSI)) PSI)") {
                tireLowThreshold = TirePressurePolicy.default.lowThresholdPSI
                saveTireThreshold()
            }
            .font(ToggTheme.text(.micro)).buttonStyle(.bordered)
        }
        .onAppear { tireLowThreshold = policy.lowThresholdPSI }
    }

    private func saveTireThreshold() {
        let policy = TirePressurePolicy(
            lowThresholdPSI: tireLowThreshold,
            criticalThresholdPSI: tireLowThreshold - 4
        )
        TirePressureSettings().policy = policy
    }

    private func tireBox(_ position: TirePosition) -> some View {
        let reading = tires.first { $0.position == position }
        let severity = reading.flatMap { TirePressureSettings().policy.severity(for: $0) }
        let tint: Color = severity == .critical ? DSColor.negative : (severity == .low ? DSColor.warning : .white)
        return VStack(spacing: 4) {
            Image(systemName: severity == nil ? "car.side.fill" : "exclamationmark.triangle.fill")
                .font(ToggTheme.text(.lead))
                .foregroundStyle(severity == nil ? DSColor.accent : tint)
            Text(reading?.pressurePSI.map { "\(TurkishFormat.decimal($0, digits: 1)) PSI" } ?? "— PSI")
                .font(ToggTheme.text(.body, weight: .bold)).foregroundStyle(tint)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(reading?.temperatureC.map { "\(Int($0.rounded()))°C" } ?? "—°C")
                .font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
            Text(position.title).font(ToggTheme.text(.micro)).foregroundStyle(DSColor.muted)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(DSColor.surfaceVariant))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(position.title)
        .accessibilityValue(tireAccessibilityValue(reading, severity: severity))
    }

    private func tireAccessibilityValue(_ reading: TireReading?, severity: TirePressurePolicy.Severity?) -> String {
        guard let reading, let psi = reading.pressurePSI else { return "basınç bilgisi yok" }
        let pressure = "\(TurkishFormat.decimal(psi, digits: 1)) PSI"
        let temperature = reading.temperatureC.map { ", \(Int($0.rounded())) derece" } ?? ""
        let warning: String
        switch severity {
        case .critical: warning = ", kritik düşük basınç"
        case .low: warning = ", düşük basınç"
        case nil: warning = ""
        }
        return pressure + temperature + warning
    }

    /// 12 V akü uyarı bandı: uyarı "belirgin" olması için kartın en üstünden
    /// başlar, renk (kritik: kırmızı, uyarı: turuncu) ve kalın metinle
    /// ayrışır; ekran okuyucu için tam cümle etiketi içerir. VIN/token
    /// içermez; mesafe/menzil iddiası taşımaz.
    @ViewBuilder
    private func batteryAlertBanner(_ assessment: AuxiliaryBatteryAssessment) -> some View {
        let critical = assessment.isCritical
        let color: Color = critical ? DSColor.negative : DSColor.warning
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: critical ? "battery.0percent" : "battery.25percent")
                    .font(ToggTheme.text(.title, weight: .bold))
                    .foregroundStyle(color)
                Text(critical ? "12 V Akü Kritik Düşük" : "12 V Akü Zayıf")
                    .font(ToggTheme.text(.body, weight: .heavy))
                    .foregroundStyle(color)
                Spacer()
                Text("%\(assessment.percent)")
                    .font(ToggTheme.text(.lead, weight: .heavy))
                    .foregroundStyle(color)
            }
            Text(critical
                 ? "12 V akü %\(assessment.percent). Uzun parklarda araç açılmayabilir; en kısa sürede şarj/bakım kontrolü önerilir."
                 : "12 V akü %\(assessment.percent). Yakında şarj/bakım kontrolü önerilir.")
                .font(ToggTheme.text(.caption, weight: .semibold))
                .foregroundStyle(.white)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(color.opacity(0.16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(color.opacity(0.8), lineWidth: 1.5)
                )
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(critical ? "Uyarı: 12 volt akü kritik düşük" : "Uyarı: 12 volt akü zayıf")
        .accessibilityValue("Akü yüzde \(assessment.percent)")
    }

    private func statBox(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(color)
                Text(title).font(ToggTheme.text(.micro, weight: .semibold)).foregroundStyle(DSColor.muted)
            }
            Text(value).font(ToggTheme.text(.headline, weight: .bold).monospacedDigit()).foregroundStyle(.white)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous).fill(DSColor.surface.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous).stroke(DSColor.outline.opacity(0.5), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }

    private func warningBox(title: String, warning: Bool?) -> some View {
        let active = warning == true
        let color = active ? DSColor.negative : (warning == nil ? DSColor.muted : DSColor.positive)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: active ? "exclamationmark.triangle.fill" : (warning == nil ? "questionmark.circle" : "checkmark.circle.fill"))
                    .font(ToggTheme.text(.caption, weight: .semibold)).foregroundStyle(color)
                Text(title).font(ToggTheme.text(.micro, weight: .semibold)).foregroundStyle(DSColor.muted)
            }
            Text(warning == nil ? "—" : (active ? "Uyarı var" : "Yok"))
                .font(ToggTheme.text(.headline, weight: .bold)).foregroundStyle(color)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous).fill(DSColor.surface.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous).stroke(DSColor.outline.opacity(0.5), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(warning == nil ? "bilgi yok" : (active ? "uyarı var" : "uyarı yok"))
    }    /// 12 V trend bölümü: son 7 günün mini barları + yön özeti.
    /// Bilgi yok günler kısa soluk çizgiyle gösterilir; 0 çizilmez.
    /// Son 30 gün: her gün için bir çubuk; eksik günler gri kısa çizgi.
    /// Değerler tek tek okunabilir olsun diye en düşük/en yüksek ve kayıtlı gün sayısı yazılır.
    private func auxiliaryMonthSection(_ values: [Double?]) -> some View {
        let known = values.compactMap { $0 }
        let days = values.count
        return VStack(alignment: .leading, spacing: 6) {
            Text("Son 30 gün (12 V)")
                .font(ToggTheme.text(.caption, weight: .bold))
                .foregroundStyle(.white)
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(values.indices, id: \.self) { index in
                    if let value = values[index] {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(DSColor.accent.opacity(value <= 40 ? 0.5 : 1))
                            .frame(height: max(3, CGFloat(value) * 0.45))
                            .accessibilityLabel("\(days - 1 - index) gün önce: %\(Int(value))")
                    } else {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(DSColor.muted.opacity(0.3))
                            .frame(height: 3)
                    }
                }
            }
            .frame(height: 46, alignment: .bottom)
            HStack {
                Text("\(days - 1) gün önce")
                Spacer()
                Text("bugün")
            }
            .font(ToggTheme.text(.micro))
            .foregroundStyle(DSColor.muted)
            if let low = known.min(), let high = known.max() {
                Text("\(known.count) gün kayıtlı · en düşük %\(Int(low)) · en yüksek %\(Int(high))")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
            }
        }
    }

    private func auxiliaryTrendSection(_ trend: AuxiliaryBatteryTrend) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(trend.dailyValues.indices, id: \.self) { index in
                    if let value = trend.dailyValues[index] {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(DSColor.accent.opacity(value <= 40 ? 0.5 : 1))
                            .frame(height: max(4, CGFloat(value) * 0.3))
                    } else {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(DSColor.muted.opacity(0.35))
                            .frame(height: 4)
                    }
                }
            }
            .frame(height: 34, alignment: .bottom)

            if let summary = trend.summaryText() {
                Text("Son 7 gün: \(summary)")
                    .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
            } else {
                Text("Trend için yeterli gün yok; günler doldukça belirir.")
                    .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
            }
            // #3 erken uyarı: 7 günlük doğrudan kritik eşiğe tahmini süre.
            if let forecast = trend.forecastText() {
                Label(forecast, systemImage: "exclamationmark.triangle")
                    .font(ToggTheme.text(.caption, weight: .semibold))
                    .foregroundStyle(DSColor.warning)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Son yedi gün 12 volt akü trendi")
    }

}
