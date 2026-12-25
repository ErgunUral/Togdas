import Foundation

/// Saat kadranı (ToqdasWatchFaceView) için sunum kararı.
///
/// Neden Core'da: kadran mantığı (stale/fresh, kilit metni/renk, şarj
/// algısı, metrik biçimlendirme) test edilebilir olsun; view yalnız çizer.
/// View'daki `isStale`, `lockText`, `lockColor`, `isCharging` vb. bu
/// struct'ın karşılığıdır.
struct WatchFacePresentation: Equatable {
    let isStale: Bool
    let lockText: String
    let lockIcon: String
    let lockColor: WatchFaceColor
    let isCharging: Bool
    let chargingBandText: String?
    let closeHint: String

    enum WatchFaceColor: String, Equatable {
        case green, orange, red, secondary, primary
    }

    /// Snapshot ve şu anki zamana göre kadran sunumunu üretir.
    static func make(snapshot: WatchSnapshot?, now: Date) -> WatchFacePresentation {
        let stale: Bool
        if let snap = snapshot, let age = snap.telemetryAge {
            let elapsed = age + max(0, now.timeIntervalSince1970 - snap.updatedAt)
            stale = elapsed >= 45
        } else {
            stale = true
        }

        let locked = snapshot?.locked
        let lockText: String
        let lockIcon: String
        let lockColor: WatchFaceColor

        if stale {
            lockText = "Eski veri"
            lockIcon = "exclamationmark.triangle.fill"
            lockColor = .orange
        } else if let locked {
            lockText = locked ? "Kilitli" : "Kilit açık"
            lockIcon = locked ? "lock.fill" : "lock.open.fill"
            lockColor = locked ? .green : .orange
        } else {
            lockText = "Kilit bilinmiyor"
            lockIcon = "questionmark.circle"
            lockColor = .secondary
        }

        // Eski görüntüde kalmış "şarj" durumu kadranda gösterilmez (bitişi
        // görülmeyen şarj sonsuza kadar sürmesin).
        let chargingFresh = snapshot.map { now.timeIntervalSince1970 - $0.updatedAt <= 900 } ?? false
        let isCharging: Bool
        if !chargingFresh {
            isCharging = false
        } else if snapshot?.chargingActive == true {
            isCharging = true
        } else {
            let raw = snapshot?.chargingState?.lowercased() ?? ""
            if raw.contains("not") || raw.contains("finish")
                || raw.contains("complete") || raw.contains("schedule") {
                isCharging = false
            } else {
                isCharging = raw.contains("charg")
            }
        }

        let chargingBandText: String?
        if isCharging {
            var parts = ["Şarj sürüyor"]
            if let percent = snapshot?.batteryPercent {
                parts.append("%\(Int(percent.rounded()))")
            }
            if let target = snapshot?.chargingTargetPercent, let percent = snapshot?.batteryPercent {
                parts.append("hedef %\(target)")
                parts.append("kalan %\(max(0, target - Int(percent.rounded())))")
            }
            chargingBandText = parts.joined(separator: " · ")
        } else {
            chargingBandText = nil
        }

        let closeHint = stale ? "ESKİ VERİ · dokun, kapat" : "dokun, kapat"

        return WatchFacePresentation(
            isStale: stale,
            lockText: lockText,
            lockIcon: lockIcon,
            lockColor: lockColor,
            isCharging: isCharging,
            chargingBandText: chargingBandText,
            closeHint: closeHint
        )
    }

    /// Metrik biçimlendirme yardımcıları (view'da da kullanılır).
    static func percentText(_ value: Double?) -> String {
        guard let value else { return "—" }
        return "%\(Int(value.rounded()))"
    }

    static func temperatureText(_ value: Double?) -> String {
        guard let value else { return "—" }
        return "\(Int(value.rounded()))°"
    }

    static func rangeText(_ value: Double?) -> String {
        guard let value else { return "—" }
        return "\(Int(value.rounded())) km"
    }
}