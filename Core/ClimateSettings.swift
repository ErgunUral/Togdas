import Foundation

/// Araçta çalışan sıcaklık ile uygulamada seçili hedef ayrı tutulur.
///
/// Cihaz kanıtı (2026-12-11): Trumore'dan 24 °C ile açılan klima Toqdas'ta
/// "hedef 27 °C" görünüyordu — kayıtlı tercih varken araç değeri yok
/// sayılıyor ve ekranda tercih gösteriliyordu. Artık araçta çalışan değer
/// (doğrulanmış okuma) gösterilir; seçili hedef ayrıca ve yalnız farklıysa
/// belirtilir. Tercih araç değeriyle ezilmez.
enum ClimateTemperatureDisplay {
    /// Bu farkın altı aynı sayılır (araç 0,5 adımla bildirir).
    static let tolerance = 0.25

    /// Araç değeri yalnız geçerli aralıktaysa kabul edilir; değilse nil ("—").
    static func validReported(_ value: Double?) -> Double? {
        guard let value, value.isFinite, (16...30).contains(value) else { return nil }
        return value
    }

    static func differs(reported: Double?, selected: Double) -> Bool {
        guard let reported else { return false }
        return abs(reported - selected) >= tolerance
    }

    static func text(_ value: Double) -> String {
        String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",") + "°C"
    }

    /// Doğrulanmış durum notu.
    static func note(active: Bool, reported: Double?, selected: Double) -> String {
        guard active else { return "Klima kapalı." }
        guard let reported = validReported(reported) else {
            return "Klima açık · araç sıcaklığı bildirmedi."
        }
        var text = "Klima açık · araçta \(Self.text(reported))"
        if differs(reported: reported, selected: selected) {
            text += " · seçili hedef \(Self.text(selected)) (uygulanmadı)"
        }
        return text + "."
    }
}

/// Klima hedef sıcaklığı kalıcılığı (VIN bazlı).
///
/// Neden gerekli: okuma/yazma kodu DashboardView içinde
/// `UserDefaults.standard` üzerinden üç ayrı noktada tekrarlanıyordu;
/// davranış test edilemezdi. Anahtar biçimi önceki literalle
/// **byte-identicaldir** ("toqdas.climateTarget.<vin>").
///
/// Kasıtlı sınırlar:
/// - 16–30 °C aralık doğrulaması çağırandadır (`VehicleCommandPolicy`
///   tarafındaki kural); burada yalnız kalıcılık vardır.
/// - "Hiç kayıt yok" ile "kayıt var ama geçersiz" ayrımı yapılır:
///   `hasTarget` yalnız gerçek kayıt varken `true` döner.
/// - Sıcaklık `Double` saklanır; ondalık gösterim `TurkishFormat`'tadır.
struct ClimateSettings {
    let store: KeyValueStore

    static func targetKey(_ vin: String) -> String { "toqdas.climateTarget.\(vin)" }

    /// Kayıtlı hedef; hiç kayıt yoksa `nil` (araç durumundan ilk hedef
    /// seçme kararının çağrı tarafında verilmesi için).
    func target(vin: String) -> Double? {
        (store.object(forKey: Self.targetKey(vin)) as? NSNumber)?.doubleValue
    }

    /// Hiç kayıt var mı? (DashboardView "araç hedefini ilk kez mi
    /// alıyorum" kararında `object != nil` semantiğiyle aynıdır.)
    func hasTarget(vin: String) -> Bool {
        store.object(forKey: Self.targetKey(vin)) != nil
    }

    /// Hedef kaydeder; `nil` yazımı kaydı kaldırır.
    func setTarget(_ value: Double?, vin: String) {
        store.set(value, forKey: Self.targetKey(vin))
    }

    /// Kullanıcının son seçtiği sıcaklık (VIN bazlı).
    /// `target(vin:)` ile ayrı: bu fonksiyon "son tercih" hafızasını,
    /// `target` ise "mevcut ayarlı hedefi" tutar.
    func lastTargetTemperature(vin: String) -> Double? {
        (store.object(forKey: "toqdas.climateLastTarget.\(vin)") as? NSNumber)?.doubleValue
    }

    /// Son seçtiği sıcaklığı kaydet.
    func saveLastTargetTemperature(_ temp: Double, vin: String) {
        store.set(temp, forKey: "toqdas.climateLastTarget.\(vin)")
    }

    /// VIN için son hedef hafızada var mı?
    func hasSavedTarget(vin: String) -> Bool {
        store.object(forKey: "toqdas.climateLastTarget.\(vin)") != nil
    }
}
