import Foundation

/// Saat complication'ının veri köprüsü: watch uygulamasının aldığı
/// `WatchSnapshot`'ı app group'a yazar; widget extension okur.
///
/// Kasıtlı sınırlar (invariant korunur):
/// - Complication **yalnız gösterim verisi** taşır: anahtar, token,
///   komut kuyruğu, konum ve VIN yoktur; complication komut göndermez.
///   (Yazım WatchLink'te `WatchSnapshot.complicationCopy` ile VIN'siz yapılır.)
/// - App group sağlanamıyorsa (entitlement bekliyorsa) yazım/okuma
///   sessizce no-op olur; watch uygulamasının kendi cache'i
///   (`WatchLink`, standart UserDefaults) etkilenmez.
/// - Tazelik `WatchSnapshot.updatedAt` üzerinden çağıran tarafın
///   işidir; depo zaman yorumu yapmaz.
enum WatchComplicationStore {
    /// iPhone widget ve VehicleCommandStatus ile aynı app group.
    static let appGroup = "group.com.toqdas.ios"
    static let snapshotKey = "toqdas.watch.complication.snapshot.v1"

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroup)
    }

    /// Kodlanmış `WatchSnapshot` JSON'unu yazar.
    static func saveSnapshotData(_ data: Data) {
        defaults?.set(data, forKey: snapshotKey)
    }

    /// Kodlanmış `WatchSnapshot` JSON'unu okur; yoksa nil.
    static func snapshotData() -> Data? {
        defaults?.data(forKey: snapshotKey)
    }

    /// Depoyu temizler (iPhone bağlantısı kopunca eski veri kalmasın).
    static func clear() {
        defaults?.removeObject(forKey: snapshotKey)
    }

    // MARK: - Komplikasyon tanısı

    /// Widget eklentisinin gerçekten çalışıp çalışmadığını kanıtlamak için
    /// halka tampon (son 20 satır). VIN/değer yazılmaz: yalnız olay, aile ve
    /// "veri var/yok". Okuma: saat app group plist'i.
    static let diagnosticsKey = "toqdas.watch.widget.diag.v1"
    static let diagnosticsLimit = 20

    static func logWidget(_ message: String, now: Date = Date()) {
        guard let defaults else { return }
        var lines = defaults.stringArray(forKey: diagnosticsKey) ?? []
        lines.append("\(Int(now.timeIntervalSince1970)) · \(message)")
        if lines.count > diagnosticsLimit { lines.removeFirst(lines.count - diagnosticsLimit) }
        defaults.set(lines, forKey: diagnosticsKey)
    }
}
