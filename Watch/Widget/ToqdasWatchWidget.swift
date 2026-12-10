import SwiftUI
import WidgetKit

/// Saat komplikasyonları (WidgetKit). Yalnız `WatchComplicationStore`'dan
/// okunan **son bilinen gösterim verisi** gösterilir; komut göndermez,
/// konum kullanmaz, ağ erişimi yoktur (invariant: complication salt
/// görüntüdür). Metin/ton/halka kararı `ComplicationPresentation`'dadır
/// (Core, testli); bu dosya yalnız çizer. Veri yoksa "—"; asla 0 sahtesi yok.
struct WatchSnapshotEntry: TimelineEntry {
    let date: Date
    let presentation: ComplicationPresentation

    static let empty = WatchSnapshotEntry(date: Date(), presentation: .empty)
}

struct WatchSnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> WatchSnapshotEntry { .empty }

    func getSnapshot(in context: Context, completion: @escaping (WatchSnapshotEntry) -> Void) {
        completion(entry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchSnapshotEntry>) -> Void) {
        let now = Date()
        let snapshot = loadSnapshot()
        var entries = [WatchSnapshotEntry(date: now,
                                          presentation: .make(snapshot: snapshot, now: now))]
        // Veri 1 saat dolunca uygulama açılmadan "Eski veri"ye geçsin:
        // eskime anına ikinci kayıt (WidgetKit o anda kendisi değiştirir).
        if let staleAt = entries[0].presentation.staleAt, staleAt > now {
            let at = staleAt.addingTimeInterval(1)
            entries.append(WatchSnapshotEntry(date: at, presentation: .make(snapshot: snapshot, now: at)))
        }
        // Periyodik yenileme yok denecek kadar seyrek; asıl yenileme iPhone'dan
        // snapshot gelince `WatchLink`'in `reloadTimelines()` çağrısıdır.
        let next = Calendar.current.date(byAdding: .minute, value: 45, to: now) ?? now
        completion(Timeline(entries: entries, policy: .after(next)))
    }

    private func entry(at date: Date) -> WatchSnapshotEntry {
        WatchSnapshotEntry(date: date, presentation: .make(snapshot: loadSnapshot(), now: date))
    }

    private func loadSnapshot() -> WatchSnapshot? {
        guard let data = WatchComplicationStore.snapshotData() else { return nil }
        return try? JSONDecoder().decode(WatchSnapshot.self, from: data)
    }
}

// MARK: - Palet

/// Komplikasyon renkleri. Uygulamanın kurumsal paletiyle hizalı; widget
/// hedefi `DashboardTheme`'i derlemediği için değerler burada.
enum ComplicationPalette {
    static let accent = Color(red: 0x31 / 255, green: 0xE6 / 255, blue: 0xD0 / 255)
    static let warning = Color(red: 1.0, green: 0x91 / 255, blue: 0.0)
    static let negative = Color(red: 1.0, green: 0x3D / 255, blue: 0.0)
    static let neutral = Color(red: 0x7D / 255, green: 0x8A / 255, blue: 0x99 / 255)
    static let dimText = Color(red: 0x9A / 255, green: 0xA6 / 255, blue: 0xB2 / 255)
    static let track = Color.white.opacity(0.18)

    static func color(_ tone: VisualTone) -> Color {
        switch tone {
        case .positive: return accent
        case .warning: return warning
        case .negative: return negative
        case .neutral: return neutral
        }
    }
}

// MARK: - Araç simgesi

/// Araç üstten görünümü (gövde + ön/arka cam). Kilit simgesi üstüne biner.
struct CarTopShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let body = rect.insetBy(dx: rect.width * 0.1, dy: rect.height * 0.04)
        p.addRoundedRect(in: body, cornerSize: CGSize(width: body.width * 0.38, height: body.width * 0.38))
        return p
    }
}

struct CarLockGlyph: View {
    let presentation: ComplicationPresentation

    private var symbol: String {
        guard presentation.hasData else { return "questionmark" }
        switch presentation.lockText {
        case "Kilitli": return "lock.fill"
        case "Açık": return "lock.open.fill"
        default: return "questionmark"
        }
    }

    var body: some View {
        ZStack {
            CarTopShape()
                .stroke(ComplicationPalette.neutral, lineWidth: 2)
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(ComplicationPalette.color(presentation.lockTone))
                .widgetAccentable()
        }
        .frame(width: 22, height: 36)
        .accessibilityHidden(true)
    }
}

// MARK: - Görünümler

struct ComplicationRectangularView: View {
    let entry: WatchSnapshotEntry
    private var p: ComplicationPresentation { entry.presentation }

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            CarLockGlyph(presentation: p)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(p.lockText)
                        .font(.headline)
                        .foregroundStyle(p.isLastKnown ? ComplicationPalette.dimText : .primary)
                        .widgetAccentable()
                    if p.isLastKnown {
                        Text("son bilinen")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)
                Text(p.summaryText)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                statusLine
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder private var statusLine: some View {
        if !p.statusText.isEmpty {
            Text(p.statusText)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ComplicationPalette.color(p.isCharging && !p.isStale ? .positive : p.lockTone))
                .lineLimit(1)
        } else if let updated = p.updatedAt {
            // Güncel veride yaş kendiliğinden ilerler ("12 sn").
            Text(updated, style: .relative)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private var accessibilityText: String {
        var parts = ["Toqdas", p.lockText]
        if p.isLastKnown { parts.append("son bilinen") }
        parts.append(p.summaryText.replacingOccurrences(of: "—", with: "bilgi yok"))
        if !p.statusText.isEmpty { parts.append(p.statusText) }
        return parts.joined(separator: ", ")
    }
}

/// Halka: değer varsa kapasite göstergesi; yoksa boş iz + "—" (asla %0 değil).
struct ComplicationRing: View {
    let ring: ComplicationPresentation.Ring

    var body: some View {
        Group {
            if let fraction = ring.fraction {
                Gauge(value: min(1, max(0, fraction))) {
                    Text(ring.label)
                } currentValueLabel: {
                    Text(ring.valueText)
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .tint(ComplicationPalette.color(ring.tone))
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    Circle().stroke(ComplicationPalette.track, lineWidth: 4).padding(4)
                    Text(ring.valueText).font(.system(size: 16, weight: .semibold))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(ring.label) \(ring.valueText == "—" ? "bilgi yok" : ring.valueText)")
    }
}

struct ComplicationCircularView: View {
    let entry: WatchSnapshotEntry
    var body: some View {
        let p = entry.presentation
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: lockSymbol(p))
                    .font(.title3)
                    .foregroundStyle(ComplicationPalette.color(p.lockTone))
                    .widgetAccentable()
                Text(p.ring(.battery).valueText)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .widgetLabel { Text(shortStatus(p)) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Toqdas, \(p.lockText), \(shortStatus(p))")
    }
}

struct ComplicationInlineView: View {
    let entry: WatchSnapshotEntry
    var body: some View {
        Text(entry.presentation.inlineText)
    }
}

struct ComplicationCornerView: View {
    let entry: WatchSnapshotEntry
    var body: some View {
        let p = entry.presentation
        let battery = p.ring(.battery)
        Image(systemName: lockSymbol(p))
            .font(.title3)
            .foregroundStyle(ComplicationPalette.color(p.lockTone))
            .widgetAccentable()
            .widgetLabel {
                if let fraction = battery.fraction, !p.isStale {
                    Gauge(value: min(1, max(0, fraction))) {
                        Text("Batarya")
                    } currentValueLabel: {
                        Text(battery.valueText)
                    }
                    .tint(ComplicationPalette.color(battery.tone))
                } else {
                    Text(shortStatus(p))
                }
            }
            .accessibilityLabel("Toqdas, \(p.lockText), \(shortStatus(p))")
    }
}

private func lockSymbol(_ p: ComplicationPresentation) -> String {
    guard p.hasData else { return "questionmark" }
    if p.isStale { return p.lockText == "Kilitli" ? "lock.fill" : "exclamationmark.triangle" }
    switch p.lockText {
    case "Kilitli": return "lock.fill"
    case "Açık": return "lock.open.fill"
    default: return "questionmark"
    }
}

/// Dar etiketler için tek kelimelik durum; tek renk kadranda da ayrışır.
private func shortStatus(_ p: ComplicationPresentation) -> String {
    if !p.hasData { return "Bilgi yok" }
    if p.isStale { return "Eski veri" }
    if p.isCharging { return p.ring(.battery).valueText == "—" ? "Şarj" : "Şarj \(p.ring(.battery).valueText)" }
    return p.lockText
}

struct ToqdasWatchWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WatchSnapshotEntry

    var body: some View {
        switch family {
        case .accessoryCircular:
            ComplicationCircularView(entry: entry)
        case .accessoryInline:
            ComplicationInlineView(entry: entry)
        case .accessoryCorner:
            ComplicationCornerView(entry: entry)
        default:
            ComplicationRectangularView(entry: entry)
        }
    }
}

/// Tek ölçü komplikasyonu (batarya / 12 V / menzil): dairesel halka ya da
/// köşe göstergesi. Eski veride halka uyarı tonuna geçer ve etiket "Eski".
struct MetricComplicationView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WatchSnapshotEntry
    let metric: ComplicationPresentation.Metric

    var body: some View {
        let p = entry.presentation
        let ring = p.ring(metric)
        switch family {
        case .accessoryCorner:
            Text(ring.valueText)
                .font(.system(size: 14, weight: .semibold))
                .widgetAccentable()
                .widgetLabel {
                    if let fraction = ring.fraction {
                        Gauge(value: min(1, max(0, fraction))) {
                            Text(ring.label)
                        } currentValueLabel: {
                            Text(ring.valueText)
                        } minimumValueLabel: {
                            Text("")
                        } maximumValueLabel: {
                            Text(p.isStale ? "Eski" : ring.label)
                        }
                        .tint(ComplicationPalette.color(ring.tone))
                    } else {
                        Text(p.hasData ? "\(ring.label) —" : "Bilgi yok")
                    }
                }
                .accessibilityLabel("\(ring.label) \(ring.valueText == "—" ? "bilgi yok" : ring.valueText)")
        default:
            ComplicationRing(ring: ring)
                .widgetLabel { Text(p.isStale ? "Eski veri" : ring.label) }
        }
    }
}

// MARK: - Widget'lar

/// Ana komplikasyon. `kind` değişmez: kadrana daha önce eklenmiş olanlar kaybolmaz.
struct ToqdasWatchWidget: Widget {
    let kind: String = "ToqdasWatchWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WatchSnapshotProvider()) { entry in
            ToqdasWatchWidgetView(entry: entry)
        }
        .configurationDisplayName("Toqdas Kilit")
        .description("Kilit durumu, batarya ve menzil. Komut göndermez.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline, .accessoryCorner])
    }
}

struct ToqdasBatteryComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ToqdasBatteryComplication", provider: WatchSnapshotProvider()) { entry in
            MetricComplicationView(entry: entry, metric: .battery)
        }
        .configurationDisplayName("Toqdas Batarya")
        .description("Batarya yüzdesi; şarjda hedefle birlikte.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner])
    }
}

struct ToqdasAuxiliaryComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ToqdasAuxiliaryComplication", provider: WatchSnapshotProvider()) { entry in
            MetricComplicationView(entry: entry, metric: .auxiliary)
        }
        .configurationDisplayName("Toqdas 12 V")
        .description("12 V akü yüzdesi; ≤%40 uyarı, ≤%25 kritik.")
        .supportedFamilies([.accessoryCircular, .accessoryCorner])
    }
}

struct ToqdasRangeComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ToqdasRangeComplication", provider: WatchSnapshotProvider()) { entry in
            MetricComplicationView(entry: entry, metric: .range)
        }
        .configurationDisplayName("Toqdas Menzil")
        .description("Tahmini menzil (km).")
        .supportedFamilies([.accessoryCircular, .accessoryCorner])
    }
}

/// Uygulama giriş noktası. WidgetKit eklentisi `@main` bir
/// `WidgetBundle` ister; eksik olursa eklenti başlarken SIGTRAP ile çöker.
@main
struct ToqdasWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        ToqdasWatchWidget()
        ToqdasBatteryComplication()
        ToqdasAuxiliaryComplication()
        ToqdasRangeComplication()
    }
}

// MARK: - Önizlemeler

#if DEBUG
private enum PreviewData {
    static func snapshot(age: TimeInterval, locked: Bool? = true, battery: Double? = 78,
                         aux: Double? = 84, charging: Bool? = nil, target: Int? = nil) -> WatchSnapshot {
        WatchSnapshot(vin: "", vehicleName: "T10X", locked: locked, doorCount: 4, openDoors: 0,
                      trunkAjar: false, powerState: 0, ready: true, bleState: "ready",
                      updatedAt: Date().timeIntervalSince1970 - age, telemetryAge: 5,
                      batteryPercent: battery, rangeKM: battery.map { $0 * 4.7 },
                      outsideTemperatureC: nil, auxiliaryBatteryPercent: aux,
                      chargingActive: charging, chargingTargetPercent: target)
    }
    static let fresh = WatchSnapshotEntry(date: Date(), presentation: .make(snapshot: snapshot(age: 12), now: Date()))
    static let stale = WatchSnapshotEntry(date: Date(), presentation: .make(snapshot: snapshot(age: 4_000), now: Date()))
    static let missing = WatchSnapshotEntry(date: Date(), presentation: .make(snapshot: nil, now: Date()))
    static let charging = WatchSnapshotEntry(date: Date(), presentation: .make(
        snapshot: snapshot(age: 9, battery: 64, charging: true, target: 80), now: Date()))
}

#Preview("Dikdörtgen", as: .accessoryRectangular) {
    ToqdasWatchWidget()
} timeline: {
    PreviewData.fresh
    PreviewData.stale
    PreviewData.missing
    PreviewData.charging
}

#Preview("Dairesel batarya", as: .accessoryCircular) {
    ToqdasBatteryComplication()
} timeline: {
    PreviewData.fresh
    PreviewData.stale
    PreviewData.missing
}

#Preview("Köşe 12 V", as: .accessoryCorner) {
    ToqdasAuxiliaryComplication()
} timeline: {
    PreviewData.fresh
    PreviewData.missing
}
#endif
