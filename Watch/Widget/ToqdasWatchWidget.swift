import SwiftUI
import WidgetKit

/// Saat complication'ı (WidgetKit). Yalnız `WatchComplicationStore`'dan
/// okunan **son bilinen gösterim verisi** gösterilir; komut göndermez,
/// konum kullanmaz, ağ erişimi yoktur (invariant: complication salt
/// görüntüdür). Veri yoksa "—" gösterilir; asla 0 sahtesi yapılmaz.
struct WatchSnapshotEntry: TimelineEntry {
    let date: Date
    let vin: String
    let vehicleName: String
    let locked: Bool?
    let ready: Bool
    let updatedAt: Date?
    let batteryPercent: Double?
    let auxiliaryBatteryPercent: Double?
    let rangeKM: Double?
    let outsideTemperatureC: Double?
    let insideTemperatureC: Double?
    let chargingActive: Bool?
    let chargingState: String?
    let chargingTargetPercent: Int?

    /// App group'daki veri bir saatten eskiyse eski olarak işaretlenir;
    /// complication sessizce yanlış güncellik izlenimi vermez.
    var isStale: Bool {
        WatchSnapshot.isStale(updatedAt: updatedAt?.timeIntervalSince1970)
    }

    var isCharging: Bool {
        if chargingActive == true { return true }
        guard let raw = chargingState?.lowercased() else { return false }
        if raw.contains("not") || raw.contains("finish") || raw.contains("complete") || raw.contains("schedule") {
            return false
        }
        return raw.contains("charg")
    }

    static let empty = WatchSnapshotEntry(
        date: Date(), vin: "", vehicleName: "Toqdas", locked: nil, ready: false,
        updatedAt: nil, batteryPercent: nil, auxiliaryBatteryPercent: nil, rangeKM: nil,
        outsideTemperatureC: nil, insideTemperatureC: nil,
        chargingActive: nil, chargingState: nil, chargingTargetPercent: nil
    )
}

struct WatchSnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> WatchSnapshotEntry { .empty }

    func getSnapshot(in context: Context, completion: @escaping (WatchSnapshotEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchSnapshotEntry>) -> Void) {
        let entry = loadEntry()
        // Sürekli "şimdi + 15 dk" yenileme döngüsü yok; zaman çizelgesi
        // yalnızca app `reloadTimelines()` çağırınca yenilenir (iPhone'dan
        // snapshot geldiğinde `WatchLink` bunu yapar). Yenileme penceresi
        // 15 dakika ile sınırlandığı için periyodik istek de bütçe yemez.
        let next = Calendar.current.date(byAdding: .minute, value: 45, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry() -> WatchSnapshotEntry {
        guard let data = WatchComplicationStore.snapshotData(),
              let snap = try? JSONDecoder().decode(WatchSnapshot.self, from: data) else {
            return .empty
        }
        return WatchSnapshotEntry(
            date: Date(), vin: snap.vin, vehicleName: snap.vehicleName,
            locked: snap.locked, ready: snap.ready,
            updatedAt: Date(timeIntervalSince1970: snap.updatedAt),
            batteryPercent: snap.batteryPercent,
            auxiliaryBatteryPercent: snap.auxiliaryBatteryPercent,
            rangeKM: snap.rangeKM,
            outsideTemperatureC: snap.outsideTemperatureC,
            insideTemperatureC: snap.insideTemperatureC,
            chargingActive: snap.chargingActive,
            chargingState: snap.chargingState,
            chargingTargetPercent: snap.chargingTargetPercent
        )
    }
}

// MARK: - Görünümler

struct ComplicationRectangularView: View {
    let entry: WatchSnapshotEntry

    private var lockText: String {
        if entry.isStale { return "Eski veri" }
        guard let locked = entry.locked else { return "Bilinmiyor" }
        return locked ? "Kilitli" : "Açık"
    }

    private var lockIcon: String {
        if entry.isStale { return "exclamationmark.triangle" }
        guard let locked = entry.locked else { return "questionmark.circle" }
        return locked ? "lock.fill" : "lock.open.fill"
    }

    private var lockColor: Color {
        if entry.isStale { return .orange }
        guard let locked = entry.locked else { return .secondary }
        return locked ? .green : .orange
    }

    private var chargeText: String {
        guard entry.isCharging else { return "" }
        var parts: [String] = []
        if let p = entry.batteryPercent { parts.append("%\(Int(p.rounded()))") }
        if let t = entry.chargingTargetPercent { parts.append("hedef %\(t)") }
        return parts.isEmpty ? "Şarj sürüyor" : "Şarj " + parts.joined(separator: " · ")
    }

    private var tempText: String? {
        let inside = entry.insideTemperatureC.map { "İç \(Int($0.rounded()))°" }
        let outside = entry.outsideTemperatureC.map { "Dış \(Int($0.rounded()))°" }
        let parts = [inside, outside].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: lockIcon)
                    .foregroundStyle(lockColor)
                Text(lockText)
                    .font(.headline)
                    .foregroundStyle(lockColor)
                Spacer(minLength: 0)
                if entry.isCharging {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(.green)
                        .font(.caption2)
                }
            }
            Text(entry.vehicleName)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            HStack(spacing: 6) {
                if let p = entry.batteryPercent {
                    Label("%\(Int(p.rounded()))", systemImage: entry.isCharging ? "battery.100percent.bolt" : "battery.50percent")
                }
                if let r = entry.rangeKM {
                    Label("\(Int(r.rounded())) km", systemImage: "road.lanes")
                }
                if let aux = entry.auxiliaryBatteryPercent {
                    Label("12V %\(Int(aux.rounded()))", systemImage: "bolt.batteryblock")
                }
            }
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .lineLimit(1)

            if let tempText {
                Text(tempText)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            if entry.isCharging {
                Text(chargeText)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.green)
                    .lineLimit(1)
            }
        }
    }
}

struct ComplicationCircularView: View {
    let entry: WatchSnapshotEntry

    private var icon: String {
        if entry.isStale { return "exclamationmark.triangle" }
        guard let locked = entry.locked else { return "questionmark" }
        return locked ? "lock.fill" : "lock.open.fill"
    }

    private var color: Color {
        if entry.isStale { return .orange }
        guard let locked = entry.locked else { return .gray }
        return locked ? .green : .orange
    }

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 1) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
                if let p = entry.batteryPercent {
                    Text("%\(Int(p.rounded()))")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .widgetLabel {
            if entry.isCharging {
                Text("Şarj")
            } else if entry.isStale {
                Text("Eski")
            } else {
                Text(entry.locked == true ? "Kilitli" : (entry.locked == false ? "Açık" : "—"))
            }
        }
    }
}

struct ComplicationInlineView: View {
    let entry: WatchSnapshotEntry
    var body: some View {
        if entry.isStale {
            Text("Toqdas: Eski veri")
        } else if entry.isCharging {
            let pct = entry.batteryPercent.map { "%\(Int($0.rounded()))" } ?? ""
            let target = entry.chargingTargetPercent.map { " → %\($0)" } ?? ""
            Text("Şarj \(pct)\(target)".trimmingCharacters(in: .whitespaces))
        } else {
            let lock = entry.locked == true ? "Kilitli" : (entry.locked == false ? "Açık" : "—")
            let pct = entry.batteryPercent.map { " · %\(Int($0.rounded()))" } ?? ""
            Text("\(lock)\(pct)")
        }
    }
}

struct ComplicationCornerView: View {
    let entry: WatchSnapshotEntry

    private var icon: String {
        if entry.isStale { return "exclamationmark.triangle" }
        guard let locked = entry.locked else { return "questionmark.circle" }
        return locked ? "lock.fill" : "lock.open.fill"
    }

    private var color: Color {
        if entry.isStale { return .orange }
        guard let locked = entry.locked else { return .gray }
        return locked ? .green : .orange
    }

    var body: some View {
        Image(systemName: icon)
            .font(.title3)
            .foregroundStyle(color)
            .widgetLabel {
                if let p = entry.batteryPercent {
                    Gauge(value: min(1, max(0, p / 100.0))) {
                        Text("Batarya")
                    } currentValueLabel: {
                        Text("%\(Int(p.rounded()))")
                    }
                    .tint(entry.isCharging ? .green : (p <= 20 ? .red : .blue))
                } else {
                    Text(entry.isStale ? "Eski veri" : "Toqdas")
                }
            }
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

// MARK: - Widget

struct ToqdasWatchWidget: Widget {
    let kind: String = "ToqdasWatchWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WatchSnapshotProvider()) { entry in
            ToqdasWatchWidgetView(entry: entry)
        }
        .configurationDisplayName("Toqdas")
        .description("Araç kilidi ve özet durum.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline, .accessoryCorner])
    }
}

/// Uygulama giriş noktası. WidgetKit eklentisi `@main` bir
/// `WidgetBundle` ister; eksik olursa eklenti başlarken SIGTRAP ile çöker.
@main
struct ToqdasWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        ToqdasWatchWidget()
    }
}

#Preview(as: .accessoryRectangular) {
    ToqdasWatchWidget()
} timeline: {
    WatchSnapshotEntry.empty
}
