
import SwiftUI
import WidgetKit

/// Saat komplikasyonları (WidgetKit). Yalnız `WatchComplicationStore`'dan
/// okunan **son bilinen gösterim verisi** gösterilir; komut göndermez,
/// konum kullanmaz, ağ erişimi yoktur (invariant: complication salt
/// görüntüdür). Metin/ton/halka kararı `ComplicationPresentation` ve
/// `ComplicationPresentation.tile` içindedir (Core, testli); bu dosya
/// yalnız çizer. Veri yoksa "—"; asla 0 sahtesi yok.

// MARK: - Veri

enum ComplicationData {
    static func loadSnapshot() -> WatchSnapshot? {
        guard let data = WatchComplicationStore.snapshotData() else { return nil }
        return try? JSONDecoder().decode(WatchSnapshot.self, from: data)
    }

    /// Şimdi + (gelecekteyse) eskime anı: veri 1 saat dolunca uygulama
    /// açılmadan "Eski veri"ye geçilir.
    static func dates(for snapshot: WatchSnapshot?, now: Date) -> [Date] {
        var dates = [now]
        if let staleAt = ComplicationPresentation.make(snapshot: snapshot, now: now).staleAt, staleAt > now {
            dates.append(staleAt.addingTimeInterval(1))
        }
        return dates
    }

    /// Periyodik yenileme seyrek; asıl yenileme iPhone'dan snapshot gelince
    /// `WatchLink`'in `reloadAllTimelines()` çağrısıdır.
    static func nextRefresh(after now: Date) -> Date {
        Calendar.current.date(byAdding: .minute, value: 45, to: now) ?? now
    }
}

struct WatchSnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WatchSnapshot?
    let presentation: ComplicationPresentation
    /// Akıllı Yığın önemi (#7): kapı açık, şarj, 12 V kritik, araca bağlı.
    let relevance: TimelineEntryRelevance?

    init(date: Date, snapshot: WatchSnapshot?) {
        self.date = date
        self.snapshot = snapshot
        self.presentation = .make(snapshot: snapshot, now: date)
        let value = ComplicationRelevance.value(snapshot: snapshot, now: date)
        self.relevance = value.score > 0
            ? TimelineEntryRelevance(score: value.score, duration: value.duration) : nil
    }

    func tile(_ gauge: ComplicationGauge) -> ComplicationTile {
        ComplicationPresentation.tile(gauge, snapshot: snapshot, now: date)
    }

    static var empty: WatchSnapshotEntry { WatchSnapshotEntry(date: Date(), snapshot: nil) }
}

struct WatchSnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> WatchSnapshotEntry { .empty }

    func getSnapshot(in context: Context, completion: @escaping (WatchSnapshotEntry) -> Void) {
        completion(WatchSnapshotEntry(date: Date(), snapshot: ComplicationData.loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchSnapshotEntry>) -> Void) {
        let now = Date()
        let snapshot = ComplicationData.loadSnapshot()
        WatchComplicationStore.logWidget("timeline · \(context.family) · \(snapshot == nil ? "veri yok" : "veri var")")
        let entries = ComplicationData.dates(for: snapshot, now: now).map {
            WatchSnapshotEntry(date: $0, snapshot: snapshot)
        }
        completion(Timeline(entries: entries, policy: .after(ComplicationData.nextRefresh(after: now))))
    }
}

// MARK: - Palet

/// Komplikasyon renkleri. Uygulamanın kurumsal paletiyle hizalı; widget
/// hedefi `DashboardTheme`'i derlemediği için değerler burada.
enum ComplicationPalette {
    // iPhone kurumsal paletiyle (ToggTheme / WatchTheme) birebir hizalı.
    static let accent = Color(red: 0xD9 / 255, green: 0xB2 / 255, blue: 0x6F / 255)
    static let warning = Color(red: 1.0, green: 0x91 / 255, blue: 0.0)
    static let negative = Color(red: 1.0, green: 0x3D / 255, blue: 0.0)
    static let neutral = Color(red: 0xA7 / 255, green: 0xB4 / 255, blue: 0xC6 / 255)
    static let dimText = Color(red: 0xA7 / 255, green: 0xB4 / 255, blue: 0xC6 / 255)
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

/// Araç üstten görünümü (yuvarlatılmış gövde). Kilit simgesi üstüne biner.
struct CarTopShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let body = rect.insetBy(dx: rect.width * 0.1, dy: rect.height * 0.04)
        p.addRoundedRect(in: body, cornerSize: CGSize(width: body.width * 0.38, height: body.width * 0.38))
        return p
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

struct CarLockGlyph: View {
    let presentation: ComplicationPresentation

    var body: some View {
        ZStack {
            CarTopShape()
                .stroke(ComplicationPalette.neutral, lineWidth: 2)
            Image(systemName: lockSymbol(presentation))
                .font(.system(.footnote, weight: .bold))
                .foregroundStyle(ComplicationPalette.color(presentation.lockTone))
                .widgetAccentable()
        }
        .frame(width: 22, height: 36)
        .accessibilityHidden(true)
    }
}

// MARK: - Kilit komplikasyonu

struct ComplicationRectangularView: View {
    let entry: WatchSnapshotEntry
    private var p: ComplicationPresentation { entry.presentation }

    var body: some View {
        let aux = entry.tile(.auxiliary)
        HStack(alignment: .center, spacing: 8) {
            CarLockGlyph(presentation: p)
            VStack(alignment: .leading, spacing: 0) {
                Text("TOQDAS")
                    .font(.system(.caption2, weight: .bold))
                    .foregroundStyle(ComplicationPalette.accent)
                    .widgetAccentable()
                HStack(spacing: 4) {
                    Text(p.lockText)
                        .font(.headline)
                        .foregroundStyle(p.isLastKnown ? ComplicationPalette.dimText : .primary)
                    if p.isLastKnown {
                        Text("son bilinen")
                            .font(.system(.caption2, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)
                Text("\(p.summaryText) · 12 V \(aux.valueText)")
                    .font(.system(.caption))
                    .foregroundStyle(aux.tone == .negative || aux.tone == .warning
                                     ? ComplicationPalette.color(aux.tone) : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                statusLine
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText(aux: aux))
    }

    @ViewBuilder private var statusLine: some View {
        if !p.statusText.isEmpty {
            Text(p.statusText)
                .font(.system(.caption, weight: .semibold))
                .foregroundStyle(ComplicationPalette.color(p.isCharging && !p.isStale ? .positive : p.lockTone))
                .lineLimit(1)
        } else if let updated = p.updatedAt {
            Text(updated, style: .relative)
                .font(.system(.caption))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private func accessibilityText(aux: ComplicationTile) -> String {
        var parts = ["Toqdas", p.lockText]
        if p.isLastKnown { parts.append("son bilinen") }
        parts.append(p.summaryText.replacingOccurrences(of: "—", with: "bilgi yok"))
        parts.append("12 V \(aux.valueText == "—" ? "bilgi yok" : aux.valueText)")
        if !p.statusText.isEmpty { parts.append(p.statusText) }
        return parts.joined(separator: ", ")
    }
}

struct ComplicationCircularView: View {
    let entry: WatchSnapshotEntry
    var body: some View {
        let p = entry.presentation
        let battery = p.ring(.battery)
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: lockSymbol(p))
                    .font(.system(.headline, weight: .semibold))
                    .foregroundStyle(ComplicationPalette.color(p.lockTone))
                    .widgetAccentable()
                Text(battery.valueText)
                    .font(.system(.caption, weight: .semibold))
                    .foregroundStyle(ComplicationPalette.color(battery.tone))
                Text(shortStatus(p))
                    .font(.system(.caption2, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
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

// MARK: - Gösterge görünümleri (başlıklı)

/// Halka: değer + altında başlık. Doluluk yoksa simge + değer + başlık
/// (boş iz çizilmez; asla %0 sahtesi yok).
struct GaugeCircularView: View {
    let tile: ComplicationTile

    var body: some View {
        Group {
            if let fraction = tile.fraction {
                Gauge(value: min(1, max(0, fraction))) {
                    Text(tile.title)
                } currentValueLabel: {
                    VStack(spacing: -1) {
                        Text(tile.valueText)
                            .font(.system(.footnote, weight: .semibold))
                            .minimumScaleFactor(0.6)
                        Text(tile.title)
                            .font(.system(.caption2))
                            .foregroundStyle(.secondary)
                    }
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .tint(ComplicationPalette.color(tile.tone))
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: tile.symbol)
                            .font(.system(.caption, weight: .semibold))
                            .foregroundStyle(ComplicationPalette.color(tile.tone))
                            .widgetAccentable()
                        Text(tile.valueText)
                            .font(.system(.caption, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        Text(tile.title)
                            .font(.system(.caption2))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 3)
                }
            }
        }
        .widgetLabel { Text(tile.title) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(tile.title), \(tile.detailText.replacingOccurrences(of: "—", with: "bilgi yok"))")
    }
}

struct GaugeCornerView: View {
    let tile: ComplicationTile

    var body: some View {
        Text(tile.valueText)
            .font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(ComplicationPalette.color(tile.tone))
            .widgetAccentable()
            .widgetLabel {
                if let fraction = tile.fraction {
                    Gauge(value: min(1, max(0, fraction))) {
                        Text(tile.title)
                    } currentValueLabel: {
                        Text(tile.valueText)
                    } minimumValueLabel: {
                        Text("")
                    } maximumValueLabel: {
                        Text(tile.title)
                    }
                    .tint(ComplicationPalette.color(tile.tone))
                } else {
                    Text(tile.title)
                }
            }
            .accessibilityLabel("\(tile.title), \(tile.detailText.replacingOccurrences(of: "—", with: "bilgi yok"))")
    }
}

struct GaugeRectangularView: View {
    let tile: ComplicationTile

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: tile.symbol)
                .font(.system(.title3, weight: .semibold))
                .foregroundStyle(ComplicationPalette.color(tile.tone))
                .widgetAccentable()
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 0) {
                Text("TOQDAS · \(tile.title.uppercased())")
                    .font(.system(.caption2, weight: .bold))
                    .foregroundStyle(ComplicationPalette.accent)
                    .lineLimit(1)
                Text(tile.valueText)
                    .font(.headline)
                    .lineLimit(1)
                Text(tile.detailText)
                    .font(.system(.caption))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Toqdas, \(tile.title), \(tile.detailText.replacingOccurrences(of: "—", with: "bilgi yok"))")
    }
}

struct GaugeComplicationView: View {
    @Environment(\.widgetFamily) private var family
    let tile: ComplicationTile

    var body: some View {
        switch family {
        case .accessoryCorner: GaugeCornerView(tile: tile)
        case .accessoryRectangular: GaugeRectangularView(tile: tile)
        case .accessoryInline: Text("\(tile.title): \(tile.detailText)")
        default: GaugeCircularView(tile: tile)
        }
    }
}

// MARK: - Widget'lar

extension View {
    /// watchOS 10+ her widget görünümünün kapsayıcı arka planını
    /// `containerBackground` ile bildirmesini ister; bildirilmezse sistem
    /// içerik yerine "Please adopt containerBackground API" uyarısı çizer
    /// (cihaz kanıtı 2026-12-11, Ultra 2). Komplikasyonlar kadranın kendi
    /// zeminini kullanır: arka plan saydam.
    func complicationContainerBackground() -> some View {
        containerBackground(for: .widget) { Color.clear }
    }
}

/// Ana komplikasyon. `kind` değişmez: kadrana daha önce eklenmiş olanlar kaybolmaz.
struct ToqdasWatchWidget: Widget {
    let kind: String = "ToqdasWatchWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WatchSnapshotProvider()) { entry in
            ToqdasWatchWidgetView(entry: entry)
                .complicationContainerBackground()
        }
        .configurationDisplayName("Toqdas Kilit")
        .description("Kilit durumu, batarya, menzil ve 12 V. Komut göndermez.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline, .accessoryCorner])
    }
}

/// Her gösterge ayrı **statik** komplikasyon. App Intent (`AppIntentConfiguration`)
/// denendi; Ultra 2'de temiz kurulumdan sonra Toqdas komplikasyonları
/// listeden tamamen kayboldu (2026-12-11). Saatte çalıştığı kanıtlı
/// StaticConfiguration'a dönüldü. Batarya/12 V/Menzil kind'ları W5'ten
/// korunur (kadrana eklenmiş olanlar bozulmaz); yeni kind'lar
/// "ToqdasGauge.<rawValue>" — `rawValue` değiştirilmez.
protocol GaugeWidgetSpec {
    static var gauge: ComplicationGauge { get }
    static var kind: String { get }
}

extension GaugeWidgetSpec {
    static var kind: String { "ToqdasGauge.\(gauge.rawValue)" }
}

struct GaugeWidget<Spec: GaugeWidgetSpec>: Widget {
    init() {}

    var body: some WidgetConfiguration {
        // Ad/açıklama hazır `String` olarak verilir. İnterpolasyonlu literal
        // (`"Toqdas \(…)"`) `LocalizedStringKey` sayılıyor ve WidgetKit
        // eklentiyi açılışta SIGTRAP ile durduruyordu (cihaz çökme kaydı
        // 2026-12-11, ToqdasWatchWidget.swift:455) → komplikasyonlar listeden
        // tamamen kayboluyordu.
        let name: String = "Toqdas " + Spec.gauge.menuTitle
        let summary: String = Spec.gauge.menuTitle + ". Komut göndermez."
        return StaticConfiguration(kind: Spec.kind, provider: WatchSnapshotProvider()) { entry in
            GaugeComplicationView(tile: entry.tile(Spec.gauge))
                .complicationContainerBackground()
        }
        .configurationDisplayName(name)
        .description(summary)
        .supportedFamilies([.accessoryCircular, .accessoryCorner, .accessoryRectangular, .accessoryInline])
    }
}

enum BatterySpec: GaugeWidgetSpec {
    static let gauge = ComplicationGauge.battery
    static let kind = "ToqdasBatteryComplication"
}
enum AuxiliarySpec: GaugeWidgetSpec {
    static let gauge = ComplicationGauge.auxiliary
    static let kind = "ToqdasAuxiliaryComplication"
}
enum RangeSpec: GaugeWidgetSpec {
    static let gauge = ComplicationGauge.range
    static let kind = "ToqdasRangeComplication"
}
enum ChargingSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.charging }
enum ChargeFinishSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.chargeFinish }
enum DoorsSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.doors }
enum InsideTempSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.insideTemperature }
enum OutsideTempSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.outsideTemperature }
enum ClimateSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.climate }
enum TireSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.tire }
enum MaintenanceSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.maintenance }
enum OdometerSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.odometer }
enum LastCommandSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.lastCommand }
enum LinkSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.link }
enum ProximitySpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.proximity }
enum LastSeenSpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.lastSeen }
enum SessionQualitySpec: GaugeWidgetSpec { static let gauge = ComplicationGauge.sessionQuality }

typealias ToqdasAuxiliaryComplication = GaugeWidget<AuxiliarySpec>

/// Uygulama giriş noktası. WidgetKit eklentisi `@main` bir
/// `WidgetBundle` ister; eksik olursa eklenti başlarken SIGTRAP ile çöker.
@main
struct ToqdasWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        ToqdasWatchWidget()
        GaugeWidget<BatterySpec>()
        GaugeWidget<AuxiliarySpec>()
        GaugeWidget<RangeSpec>()
        GaugeWidget<ChargingSpec>()
        GaugeWidget<ChargeFinishSpec>()
        GaugeWidget<DoorsSpec>()
        GaugeWidget<InsideTempSpec>()
        GaugeWidget<OutsideTempSpec>()
        GaugeWidget<ClimateSpec>()
        GaugeWidget<TireSpec>()
        GaugeWidget<MaintenanceSpec>()
        GaugeWidget<OdometerSpec>()
        GaugeWidget<LastCommandSpec>()
        GaugeWidget<LinkSpec>()
        GaugeWidget<ProximitySpec>()
        GaugeWidget<LastSeenSpec>()
        GaugeWidget<SessionQualitySpec>()
    }
}

// MARK: - Önizlemeler

#if DEBUG
private enum PreviewData {
    static func snapshot(age: TimeInterval) -> WatchSnapshot {
        WatchSnapshot(vin: "", vehicleName: "T10X", locked: true, doorCount: 4, openDoors: 1,
                      trunkAjar: false, powerState: 0, ready: true, bleState: "Komut hazır",
                      updatedAt: Date().timeIntervalSince1970 - age, telemetryAge: 5,
                      batteryPercent: 64, rangeKM: 300, outsideTemperatureC: -1,
                      insideTemperatureC: 14, auxiliaryBatteryPercent: 75, odometerKM: 27_942,
                      chargingActive: true, chargingTargetPercent: 80, chargingRatePerMinute: 0.4,
                      tireMinPSI: 29, tireMinPosition: "Sol Arka", tireMinSeverity: "low",
                      maintenanceTitle: "Periyodik", maintenanceDueKM: 30_082)
    }
    static var fresh: WatchSnapshotEntry { WatchSnapshotEntry(date: Date(), snapshot: snapshot(age: 12)) }
    static var stale: WatchSnapshotEntry { WatchSnapshotEntry(date: Date(), snapshot: snapshot(age: 4_000)) }
}

#Preview("Kilit · dikdörtgen", as: .accessoryRectangular) {
    ToqdasWatchWidget()
} timeline: {
    PreviewData.fresh
    PreviewData.stale
    WatchSnapshotEntry.empty
}

#Preview("12 V · dairesel", as: .accessoryCircular) {
    ToqdasAuxiliaryComplication()
} timeline: {
    PreviewData.fresh
    PreviewData.stale
    WatchSnapshotEntry.empty
}
#endif
