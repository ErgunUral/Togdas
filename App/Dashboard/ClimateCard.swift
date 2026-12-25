// Klima ve iklimlendirme kartı
// DashboardView'dan ayrıldı (2026-11-12) — yalnız taşıma; davranış değişikliği yok.

import SwiftUI

// MARK: - Klima

struct ClimateCard: View {
    let isOn: Bool
    let known: Bool
    @Binding var temperature: Double
    let busy: Bool
    let note: String?
    let onToggle: () -> Void
    let onApplyTemperature: () -> Void
    /// Önceden seçilen / hafızalanmış hedef sıcaklık (opsiyel)
    let lastTemperature: Double?
    /// Aracın son doğrulanmış okumada bildirdiği sıcaklık (Trumore vb. başka
    /// yerden ayarlanmış olabilir). Seçili hedeften ayrı gösterilir.
    var reportedTemperature: Double? = nil

    private var mismatch: Bool {
        isOn && ClimateTemperatureDisplay.differs(reported: reportedTemperature, selected: temperature)
    }

    /// Hero sıcaklık sayısı: 38pt sabit boyut ölçek tablosuna girmeyecek
    /// kadar büyük; `@ScaledMetric` ile Dynamic Type'a oranlı büyür.
    @ScaledMetric(relativeTo: .title) private var heroTemperatureSize: CGFloat = 38

    private var subtitle: String {
        if busy { return "İşlem sürüyor…" }
        if !known { return "Durum bilinmiyor · dokunarak dene" }
        return isOn ? "Otomatik iklimlendirme aktif" : "Kapalı"
    }

    /// Tek bakışta okunan durum rozeti. Renk tek başına anlam taşımasın diye
    /// metin her zaman yazılır (renk körlüğü + Dynamic Type).
    private var badgeText: String {
        if busy { return "İŞLENİYOR" }
        if !known { return "BİLİNMİYOR" }
        return isOn ? "AÇIK" : "KAPALI"
    }

    private var badgeColor: Color {
        if busy || !known { return DSColor.warning }
        return isOn ? DSColor.info : DSColor.muted
    }

    private var badgeBackground: Color {
        if busy || !known { return DSColor.warning.opacity(0.16) }
        return isOn ? DSColor.info.opacity(0.18) : DSColor.surfaceVariant
    }

    private var statusBadge: some View {
        Text(badgeText)
            .font(ToggTheme.text(.micro, weight: .bold))
            .tracking(0.6)
            .lineLimit(1)
            .foregroundStyle(badgeColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(badgeBackground))
            .overlay(Capsule().stroke(badgeColor.opacity(0.35), lineWidth: 1))
            // Durum zaten toggle'ın accessibilityValue'sinde ve alt yazıda var.
            .accessibilityHidden(true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(isOn ? DSColor.info.opacity(0.2) : DSColor.surfaceVariant)
                            .frame(width: 36, height: 36)
                        Image(systemName: "snowflake")
                            .font(ToggTheme.text(.headline))
                            .foregroundStyle(isOn ? DSColor.info : DSColor.muted)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Klima & İklimlendirme")
                            .font(ToggTheme.text(.lead, weight: .bold)).foregroundStyle(.white)
                        HStack(spacing: 6) {
                            statusBadge
                            Text(subtitle)
                                .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                                .lineLimit(2)
                        }
                    }
                }
                Spacer()
                Button(action: onToggle) {
                    ZStack(alignment: isOn ? .trailing : .leading) {
                        Capsule()
                            .fill(isOn ? DSColor.info : DSColor.outline.opacity(0.5))
                            .frame(width: 52, height: 30)
                        Circle()
                            .fill(.white)
                            .frame(width: 24, height: 24)
                            .padding(3)
                    }
                    // Görsel kapsül 52×30; vurma hedefi en az 44pt (HIG).
                    .frame(minWidth: 52, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Klima")
                .accessibilityValue(isOn ? "Açık" : "Kapalı")
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Klimayı açar veya kapatır")
                .disabled(busy)
                .opacity(busy ? 0.6 : 1)
            }

            HStack {
                circleButton("minus") { temperature = ClimateTargetScale.clamped(temperature - 1) }
                    .disabled(busy)
                Spacer()
                VStack(spacing: 2) {
                    // Klima açıkken büyük değer aracın bildirdiği sıcaklıktır; seçili hedef altta.
                    // Hedef tam derece; araçtan okunan değer ondalıklı kalır (araç 0,5 adım bildirir).
                    Text(showsVehicle
                         ? "\(TurkishFormat.decimal(heroValue, digits: 1))°C"
                         : "\(Int(heroValue.rounded()))°C")
                        .font(.system(size: heroTemperatureSize, weight: .black))
                        .foregroundStyle(showsVehicle ? DSColor.info : (isOn ? DSColor.info : DSColor.muted))
                    if showsVehicle {
                        Text("Seçili hedef \(Int(temperature.rounded()))°C")
                            .font(ToggTheme.text(.caption, weight: mismatch ? .bold : .regular))
                            .foregroundStyle(mismatch ? DSColor.warning : DSColor.muted)
                    } else if let lastTemp = lastTemperature {
                        Text("Son: \(TurkishFormat.decimal(lastTemp, digits: 1))°C")
                            .font(.caption2).foregroundStyle(DSColor.muted)
                    }
                    Text(showsVehicle ? "Araçta" : "Hedef Sıcaklık")
                        .font(ToggTheme.text(.caption)).foregroundStyle(DSColor.muted)
                }
                Spacer()
                circleButton("plus") { temperature = ClimateTargetScale.clamped(temperature + 1) }
                    .disabled(busy)
            }

            if isOn {
                Button(action: onApplyTemperature) {
                    Label("Sıcaklığı Uygula", systemImage: "thermometer.medium")
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(DSColor.info)
                        )
                }
                .buttonStyle(.plain)
                .disabled(busy)
            } else {
                Text("Klima açılırken hedef \(TurkishFormat.decimal(temperature, digits: 1))°C uygulanır.")
                    .font(.caption2).foregroundStyle(DSColor.muted)
            }

            if let note {
                Text(note)
                    .font(.caption2)
                    .foregroundStyle(DSColor.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text("Komut Togg uzaktan kontrol servisine gönderilir; araç durumu ayrıca doğrulanır.")
                .font(.caption2).foregroundStyle(DSColor.muted)
        }
        .padding(20)
        .dsCard()
    }

    /// Klima açık ve araçtan geçerli bir değer geldiyse araç değeri gösterilir.
    private var showsVehicle: Bool { isOn && known && reportedTemperature != nil }

    private var heroValue: Double {
        if showsVehicle, let reported = reportedTemperature { return reported }
        return temperature
    }

    private func circleButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(ToggTheme.text(.headline, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(Circle().fill(DSColor.surfaceVariant))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(icon == "minus" ? "Sıcaklığı azalt" : "Sıcaklığı artır")
    }
}
