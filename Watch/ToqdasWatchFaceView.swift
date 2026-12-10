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
    /// Kadran tam ekran katman olarak gösterildiğinde kapatma buradan
    /// yönetilir. Sunum ortamı (`fullScreenCover` vb.) kullanılırsa
    /// `dismiss` yedeği devrededir.
    var onClose: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    private func close() {
        if let onClose { onClose() } else { dismiss() }
    }

    /// Toqdas kurumsal vurgusu (iPhone paletiyle aynı: 0x00D2C8).
    private let accent = Color(red: 0, green: 0xD2 / 255, blue: 0xC8 / 255)

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            face(now: timeline.date)
        }
    }

    // MARK: - Ana yerleşim

    private func face(now: Date) -> some View {
        let stale = isStale(at: now)
        return ZStack {
            Color.black.ignoresSafeArea()

            // Halka TAM EKRAN merkezinde çizilir. Safe area üstte sistem
            // saati için boşluk bıraktığından, güvenli alan merkezi ekran
            // merkezinin altına düşer; bu da kadranın "aşağı kaymış"
            // görünmesine yol açıyordu. GeometryReader'ı safe area dışına
            // taşıyarak halka ekranın gerçek merkezine oturtulur; metin
            // katmanı ise sistem saatiyle çakışmaması için güvenli alanda
            // kalır.
            GeometryReader { geo in
                ZStack {
                    bezel(in: geo.size)
                        .opacity(stale ? 0.35 : 1)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topRow(stale: stale)

                Spacer(minLength: 2)

                Text(now, format: .dateTime.hour().minute())
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(stale ? Color.secondary : Color.primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                Text(now, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer(minLength: 2)

                metricGrid(stale: stale)
                    .padding(.horizontal, 2)

                if isCharging {
                    chargingBand(at: now)
                        .padding(.top, 4)
                }

                Text(stale ? "ESKİ VERİ · dokun, kapat" : "dokun, kapat")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(stale ? Color.orange : Color.secondary.opacity(0.7))
                    .padding(.top, 4)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
        }
        .contentShape(Rectangle())
        .onTapGesture { close() }
    }

    // MARK: - Üst satır: araç + kilit

    private func topRow(stale: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: lockIcon(stale: stale))
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(lockColor(stale: stale))
            Text(lockText(stale: stale))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(lockColor(stale: stale))
            Spacer(minLength: 0)
            Text(snapshot?.vehicleName ?? "Toqdas")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    // MARK: - Kenar göstergesi (batarya yayı)

    /// Kadranın dış halkası: batarya yüzdesi. Şarj sırasında yeşil,
    /// normalde kurumsal vurgu. Değer yoksa yalnız soluk ray çizilir.
    private func bezel(in size: CGSize) -> some View {
        let diameter = min(size.width, size.height) - 10
        let percent = snapshot?.batteryPercent
        return ZStack {
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 5)
            if let percent {
                Circle()
                    .trim(from: 0, to: max(0.002, min(1, percent / 100)))
                    .stroke(
                        isCharging ? Color.green : accent,
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }
        }
        .frame(width: diameter, height: diameter)
    }

    // MARK: - Metrik ızgarası

    private func metricGrid(stale: Bool) -> some View {
        let dim: Color = stale ? .secondary : .primary
        return VStack(spacing: 6) {
            HStack(spacing: 6) {
                metric(title: "Batarya",
                       value: percentText(snapshot?.batteryPercent),
                       icon: isCharging ? "battery.100percent.bolt" : "battery.75",
                       tint: isCharging ? .green : dim)
                metric(title: "Menzil",
                       value: rangeText,
                       icon: "road.lanes",
                       tint: dim)
            }
            HStack(spacing: 6) {
                metric(title: "İç sıcaklık",
                       value: temperature(snapshot?.insideTemperatureC),
                       icon: "thermometer.medium",
                       tint: dim)
                metric(title: "Dış sıcaklık",
                       value: temperature(snapshot?.outsideTemperatureC),
                       icon: "thermometer.sun",
                       tint: dim)
            }
            HStack(spacing: 6) {
                metric(title: "12V akü",
                       value: percentText(snapshot?.auxiliaryBatteryPercent),
                       icon: "bolt.batteryblock",
                       tint: auxColor(stale: stale))
                metric(title: "Şarj",
                       value: chargingValue,
                       icon: "bolt.fill",
                       tint: isCharging ? .green : dim)
            }
        }
    }

    private func metric(title: String, value: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint.opacity(0.9))
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(value)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }

    // MARK: - Şarj bandı

    private func chargingBand(at now: Date) -> some View {
        var parts: [String] = ["Şarj sürüyor"]
        if let percent = snapshot?.batteryPercent {
            parts.append("%\(Int(percent.rounded()))")
        }
        if let target = snapshot?.chargingTargetPercent, let percent = snapshot?.batteryPercent {
            parts.append("hedef %\(target)")
            parts.append("kalan %\(max(0, target - Int(percent.rounded())))")
        }
        return Text(parts.joined(separator: " · "))
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.green)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .background(
                Capsule().fill(Color.green.opacity(0.16))
            )
    }

    // MARK: - Durum ve biçimlendirme

    private var isCharging: Bool {
        if snapshot?.chargingActive == true { return true }
        guard let raw = snapshot?.chargingState?.lowercased() else { return false }
        if raw.contains("not") || raw.contains("finish")
            || raw.contains("complete") || raw.contains("schedule") {
            return false
        }
        return raw.contains("charg")
    }

    private func telemetryAge(at now: Date) -> TimeInterval? {
        guard let snapshot, let age = snapshot.telemetryAge else { return nil }
        // Saat/telefon saat sapmasında küçük negatif fark 0'a kelepçelenir.
        return age + max(0, now.timeIntervalSince1970 - snapshot.updatedAt)
    }

    private func isStale(at now: Date) -> Bool {
        guard snapshot != nil, let age = telemetryAge(at: now) else { return true }
        return age >= 45
    }

    private func lockText(stale: Bool) -> String {
        if stale { return "Eski veri" }
        guard let locked = snapshot?.locked else { return "Kilit bilinmiyor" }
        return locked ? "Kilitli" : "Kilit açık"
    }

    private func lockIcon(stale: Bool) -> String {
        if stale { return "exclamationmark.triangle.fill" }
        guard let locked = snapshot?.locked else { return "questionmark.circle" }
        return locked ? "lock.fill" : "lock.open.fill"
    }

    private func lockColor(stale: Bool) -> Color {
        if stale { return .orange }
        guard let locked = snapshot?.locked else { return .secondary }
        return locked ? .green : .orange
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
        guard !stale, let aux = snapshot?.auxiliaryBatteryPercent else { return .secondary }
        if aux <= 30 { return .red }
        if aux <= 50 { return .orange }
        return .primary
    }

    private var chargingValue: String {
        if isCharging {
            if let target = snapshot?.chargingTargetPercent { return "Hedef %\(target)" }
            return "Sürüyor"
        }
        if snapshot?.chargingActive == false { return "Yok" }
        return "—"
    }
}
