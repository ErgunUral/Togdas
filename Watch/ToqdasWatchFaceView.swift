import SwiftUI

/// "Toq Kadran": Apple Watch kadranı gibi tam ekran araç kadranı.
///
/// Kasıtlı sınırlar:
/// - Yalnız **son bilinen snapshot** ile çalışır; araç komutu göndermez,
///   konum/ağ kullanmaz (complication ile aynı salt-görüntü ilkesi).
/// - Saat uygulaması açıkken canlıdır (1 sn'lik `TimelineView`); veri yine
///   iPhone'dan gelen snapshot hızıyla güncellenir. Kadran kendi başına
///   araçla konuşmaz.
/// - Eksik değer `—`; 0 uydurulmaz. VIN hiçbir yerde gösterilmez.
struct ToqdasWatchFaceView: View {
    let snapshot: WatchSnapshot?
    var onClose: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func close() {
        if let onClose { onClose() } else { dismiss() }
    }

    private let accent = WatchTheme.accent

    private func colorFor(_ faceColor: WatchFacePresentation.WatchFaceColor) -> Color {
        switch faceColor {
        case .green: return WatchTheme.positive
        case .orange: return WatchTheme.warning
        case .red: return WatchTheme.negative
        case .secondary: return WatchTheme.muted
        case .primary: return WatchTheme.primary
        }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            face(now: timeline.date)
        }
    }

    private func face(now: Date) -> some View {
        let presentation = WatchFacePresentation.make(snapshot: snapshot, now: now)
        let stale = presentation.isStale
        return ZStack {
            WatchTheme.background.ignoresSafeArea()

            GeometryReader { geo in
                ZStack {
                    bezel(in: geo.size, presentation: presentation)
                        .opacity(stale ? 0.35 : 1)
                        .animation(
                            reduceMotion ? nil : .easeInOut(duration: 0.3),
                            value: stale
                        )
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topRow(presentation: presentation)

                Spacer(minLength: WatchTheme.xs)

                Text(now, format: .dateTime.hour().minute())
                    .font(WatchTheme.fontDisplay)
                    .monospacedDigit()
                    .foregroundStyle(stale ? WatchTheme.muted : WatchTheme.primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                Text(now, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                    .font(WatchTheme.fontCaption)
                    .foregroundStyle(WatchTheme.muted)
                    .textCase(.uppercase)

                Spacer(minLength: WatchTheme.xs)

                metricGrid(presentation: presentation)
                    .padding(.horizontal, WatchTheme.xxs)

                if presentation.isCharging, let bandText = presentation.chargingBandText {
                    Text(bandText)
                        .font(WatchTheme.fontSection)
                        .foregroundStyle(WatchTheme.positive)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, WatchTheme.xs)
                        .background(Capsule().fill(WatchTheme.positive.opacity(0.16)))
                        .overlay(Capsule().stroke(WatchTheme.positive.opacity(0.35), lineWidth: 0.5))
                        .padding(.top, WatchTheme.xs)
                }

                Text(presentation.closeHint)
                    .font(WatchTheme.fontLabel)
                    .foregroundStyle(stale ? WatchTheme.warning : WatchTheme.muted.opacity(0.8))
                    .padding(.top, WatchTheme.xs)
            }
            .padding(.horizontal, WatchTheme.lg + WatchTheme.sm)
            .padding(.vertical, WatchTheme.md)
        }
        .contentShape(Rectangle())
        .onTapGesture { close() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Toq Kadran. Araç durumu gösteriliyor. Çıkmak için dokunun.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: "Kapat") { close() }
    }

    // MARK: - Üst satır

    private func topRow(presentation: WatchFacePresentation) -> some View {
        let lockTint = colorFor(presentation.lockColor)
        return HStack(spacing: WatchTheme.sm) {
            HStack(spacing: WatchTheme.xs) {
                Image(systemName: presentation.lockIcon)
                    .font(WatchTheme.fontFootnoteBold)
                    .accessibilityHidden(true)
                Text(presentation.lockText)
                    .font(WatchTheme.fontFootnoteSemibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(lockTint)
            .padding(.horizontal, WatchTheme.sm)
            .padding(.vertical, WatchTheme.xxs)
            .background(Capsule().fill(lockTint.opacity(0.16)))
            .overlay(Capsule().stroke(lockTint.opacity(0.35), lineWidth: 0.5))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Kilit durumu: \(presentation.lockText)")
            Spacer(minLength: WatchTheme.xs)
            Text(snapshot?.vehicleName ?? "Toqdas")
                .font(WatchTheme.fontLabel)
                .foregroundStyle(WatchTheme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    // MARK: - Kenar göstergesi

    private func bezel(in size: CGSize, presentation: WatchFacePresentation) -> some View {
        let diameter = min(size.width, size.height) - 10
        let percent = snapshot?.batteryPercent
        return ZStack {
            Circle()
                .stroke(WatchTheme.outline, lineWidth: 5)
            if let percent {
                Circle()
                    .trim(from: 0, to: max(0.002, min(1, percent / 100)))
                    .stroke(
                        presentation.isCharging ? WatchTheme.positive : accent,
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(
                        reduceMotion ? nil : .easeInOut(duration: 0.35),
                        value: percent
                    )
                    .animation(
                        reduceMotion ? nil : .easeInOut(duration: 0.3),
                        value: presentation.isCharging
                    )
            }
        }
        .frame(width: diameter, height: diameter)
    }

    // MARK: - Metrik ızgarası

    private func metricGrid(presentation: WatchFacePresentation) -> some View {
        let stale = presentation.isStale
        let dim: Color = stale ? WatchTheme.muted : WatchTheme.primary
        return VStack(spacing: WatchTheme.sm) {
            HStack(spacing: WatchTheme.sm) {
                metric(title: "Batarya",
                       value: percentText(snapshot?.batteryPercent),
                       icon: presentation.isCharging ? "battery.100percent.bolt" : "battery.75",
                       tint: presentation.isCharging ? WatchTheme.positive : dim)
                metric(title: "Menzil",
                       value: rangeText,
                       icon: "road.lanes",
                       tint: dim)
            }
            HStack(spacing: WatchTheme.sm) {
                metric(title: "İç sıcaklık",
                       value: temperature(snapshot?.insideTemperatureC),
                       icon: "thermometer.medium",
                       tint: dim)
                metric(title: "Dış sıcaklık",
                       value: temperature(snapshot?.outsideTemperatureC),
                       icon: "thermometer.sun",
                       tint: dim)
            }
            HStack(spacing: WatchTheme.sm) {
                metric(title: "12V akü",
                       value: percentText(snapshot?.auxiliaryBatteryPercent),
                       icon: "bolt.batteryblock",
                       tint: auxColor(stale: stale))
                metric(title: "Şarj",
                       value: chargingValue(isCharging: presentation.isCharging),
                       icon: "bolt.fill",
                       tint: presentation.isCharging ? WatchTheme.positive : dim)
            }
        }
    }

    private func metric(title: String, value: String, icon: String, tint: Color) -> some View {
        HStack(spacing: WatchTheme.xs) {
            Image(systemName: icon)
                .font(WatchTheme.fontCaptionSemibold)
                .foregroundStyle(tint.opacity(0.9))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: WatchTheme.xxs) {
                Text(title)
                    .font(WatchTheme.fontLabel)
                    .foregroundStyle(WatchTheme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(value)
                    .font(WatchTheme.fontValue)
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, WatchTheme.sm)
        .padding(.vertical, WatchTheme.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.row, style: .continuous)
                .fill(WatchTheme.surfaceVariant)
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.row, style: .continuous)
                .stroke(WatchTheme.outlineSubtle, lineWidth: 0.5)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }

    private var rangeText: String {
        guard let km = snapshot?.rangeKM else { return "—" }
        return "\(Int(km.rounded())) km"
    }

    private func percentText(_ value: Double?) -> String {
        guard let value else { return "—" }
        return "%\(Int(value.rounded()))"
    }

    private func temperature(_ value: Double?) -> String {
        guard let value else { return "—" }
        return "\(Int(value.rounded()))°"
    }

    private func auxColor(stale: Bool) -> Color {
        guard !stale, let aux = snapshot?.auxiliaryBatteryPercent else { return WatchTheme.muted }
        if aux <= 30 { return WatchTheme.negative }
        if aux <= 50 { return WatchTheme.warning }
        return WatchTheme.primary
    }

    private func chargingValue(isCharging: Bool) -> String {
        if isCharging {
            if let target = snapshot?.chargingTargetPercent { return "Hedef %\(target)" }
            return "Sürüyor"
        }
        if snapshot?.chargingActive == false { return "Yok" }
        return "—"
    }
}
