import Foundation

/// WidgetKit'in uygulama ile paylaştığı salt okunur, hassas olmayan araç özeti.
/// VIN, oturum token'ı, sertifika ve anahtar malzemesi bu depoya yazılmaz.
struct VehicleWidgetSnapshot: Codable, Equatable {
    let vehicleName: String
    let plate: String?
    let locked: Bool?
    let batteryPercent: Double?
    let rangeKM: Double?
    /// Bu ayın gerçek şarj harcaması; kayıt yoksa nil. Tahmin yazılmaz.
    let monthlyChargeSpendTRY: Double?
    let bleReady: Bool
    let bleUpdatedAt: Date?
    let cloudUpdatedAt: Date?
    /// Telefonun API yanıtını aldığı an; araç verisinin `cloudUpdatedAt` zamanından ayrıdır.
    var cloudReceivedAt: Date?
    let savedAt: Date
    /// Son bilinen toplam kilometre; önbellekte yoksa nil. Tahmin yazılmaz.
    var odometerKM: Double?
    /// Son bilinen dış sıcaklık (°C); önbellekte yoksa nil.
    var outsideTemperatureC: Double?
    /// Son bilinen iç sıcaklık (°C); önbellekte yoksa nil.
    var insideTemperatureC: Double?
    /// Son bilinen 12 V akü yüzdesi; bulut verisi yoksa nil ("—" gösterilir).
    /// Eşik kararı widget'ta AuxiliaryBatteryPolicy ile verilir; bu alan
    /// yalnızca ham değer taşır.
    var auxiliaryBatteryPercent: Double?
    /// Garajdaki araç sayısı; tek araçsa gizlenir, gizlilik için VIN/iskelet yok.
    var vehicleCount: Int?
    /// Son 7 günün 12 V akü değerleri eskiden yeniye; kaydı olmayan gün nil
    /// ("—"). VIN'siz gösterim verisi: widget grafik bunu çizer, gerçek 0
    /// değeri `0.0` korunur, eksik gün asla 0 sayılmaz.
    var auxiliaryHistoryPercents: [Double?] = []
    /// Şarj sürerken hazır metinler (ChargingCostEstimate; VIN yok).
    var chargingAdded: String?
    var chargingRemaining: String?
    var chargingPower: String?
    /// Son API/BLE örneğinde şarjın gerçekten aktif olup olmadığı.
    /// Widget'ın eski "şarj sürüyor" snapshot'ında takılı kalmaması için ayrı taşınır.
    var chargingActive: Bool = false
    /// "Aralık: 1.240 ₺" (Togg kaydı) ya da "Aralık: ≈ 1.240 ₺ · 9 şarj" (tahmin).
    var monthlyChargeText: String?

    static let appGroup = "group.com.toqdas.ios"
    static let storageKey = "toqdas.widget.snapshot.v1"
    static let widgetKind = "ToqdasVehicleStatusWidget"

    var lockDataIsStale: Bool {
        guard let bleUpdatedAt else { return true }
        return Date().timeIntervalSince(bleUpdatedAt) > 5 * 60
    }

    var displayBattery: String {
        guard let batteryPercent, batteryPercent.isFinite else { return "—" }
        return "\(Int(batteryPercent.rounded()))%"
    }

    var displayRange: String {
        guard let rangeKM, rangeKM.isFinite else { return "—" }
        return "\(Int(rangeKM.rounded())) km"
    }

    /// 12 V akü metni: Android .57 widget paritesi ("—%" / "%X").
    /// Eksik veri asla 0 gösterilmez.
    var displayAuxiliaryBattery: String {
        guard let auxiliaryBatteryPercent, auxiliaryBatteryPercent.isFinite,
              auxiliaryBatteryPercent >= 0, auxiliaryBatteryPercent <= 100 else {
            return "—%"
        }
        return AuxiliaryBatteryPolicy.percentText(auxiliaryBatteryPercent) ?? "—%"
    }

    var displayChargeSpend: String {
        guard let monthlyChargeSpendTRY, monthlyChargeSpendTRY.isFinite, monthlyChargeSpendTRY >= 0 else {
            return "—"
        }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0
        let text = formatter.string(from: NSNumber(value: monthlyChargeSpendTRY)) ?? "—"
        return "\(text) ₺"
    }

    var displayLock: String {
        guard !lockDataIsStale else { return "Veri eski" }
        switch locked {
        case true: return "Kilitli"
        case false: return "Kilit açık"
        case nil: return "—"
        }
    }

    var displayOdometer: String {
        guard let odometerKM, odometerKM.isFinite, odometerKM >= 0 else { return "— km" }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.maximumFractionDigits = 0
        let text = formatter.string(from: NSNumber(value: odometerKM.rounded())) ?? "—"
        return "\(text) km"
    }

    /// Eksik veri "—" kuralı; gerçek 0°C değeri "0°C" kalır.
    var displayOutsideTemperature: String {
        guard let outsideTemperatureC, outsideTemperatureC.isFinite, outsideTemperatureC >= -60, outsideTemperatureC <= 60 else {
            return "—°C"
        }
        return "\(Int(outsideTemperatureC.rounded()))°C"
    }

    var displayInsideTemperature: String {
        guard let insideTemperatureC, insideTemperatureC.isFinite, insideTemperatureC >= -60, insideTemperatureC <= 60 else {
            return "—°C"
        }
        return "\(Int(insideTemperatureC.rounded()))°C"
    }

    /// Tek araçta sayı gürültüdür; yalnız çoklu garajda gösterilir.
    var displayVehicleCountBadge: String? {
        guard let vehicleCount, vehicleCount > 1 else { return nil }
        return "\(vehicleCount) araç"
    }

    /// Veri yaşı rozeti. Öncelik canlı/kaydedilmiş BLE kilit bilgisi; BLE yoksa
    /// bulut telemetri zamanı kullanılır. Hiç veri yoksa "—"/bilgi yok kuralı
    /// burada da geçerlidir: 0 veya sahte tazelik yazılmaz.
    var freshnessText: String {
        if let bleUpdatedAt {
            if lockDataIsStale { return "Son BLE: \(time(bleUpdatedAt))" }
            return bleReady ? "Canlı BLE · \(time(bleUpdatedAt))" : "Son BLE · \(time(bleUpdatedAt))"
        }
        if let cloudUpdatedAt { return "Bulut · \(time(cloudUpdatedAt))" }
        return "Kilit bilgisi yok"
    }

    var displayLastAccess: String {
        let date = bleUpdatedAt ?? cloudUpdatedAt ?? savedAt
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "d MMM HH:mm"
        return formatter.string(from: date)
    }

    /// API yanıtının telefonda alındığı an. Araç telemetrisi zamanını temsil etmez.
    var displayAPIReceivedAt: String? {
        guard let cloudReceivedAt else { return nil }
        return cloudReceivedAt.formatted(date: .omitted, time: .shortened)
    }

    /// Widget ailesine göre renk: yalnızca canlı BLE yeşildir; bulut verisi
    /// tazelik taslağı vermez, turuncu ile "canlı değil" sinyali korunur.
    var freshnessIsLive: Bool {
        bleReady && !lockDataIsStale
    }

    private func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }
}

/// Eski önbellek uyumluluğu: `auxiliaryHistoryPercents` eklenmeden önce
/// yazılmış payload'lar bu alansız çözümlenir (boş grafik); aksi halde
/// tek eksik anahtar tüm snapshot'ı düşürürdü. Extension'da: ana gövdedeki
/// memberwise init korunur.
extension VehicleWidgetSnapshot {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        vehicleName = try c.decode(String.self, forKey: .vehicleName)
        plate = try c.decodeIfPresent(String.self, forKey: .plate)
        locked = try c.decodeIfPresent(Bool.self, forKey: .locked)
        batteryPercent = try c.decodeIfPresent(Double.self, forKey: .batteryPercent)
        rangeKM = try c.decodeIfPresent(Double.self, forKey: .rangeKM)
        monthlyChargeSpendTRY = try c.decodeIfPresent(Double.self, forKey: .monthlyChargeSpendTRY)
        bleReady = try c.decodeIfPresent(Bool.self, forKey: .bleReady) ?? false
        bleUpdatedAt = try c.decodeIfPresent(Date.self, forKey: .bleUpdatedAt)
        cloudUpdatedAt = try c.decodeIfPresent(Date.self, forKey: .cloudUpdatedAt)
        cloudReceivedAt = try c.decodeIfPresent(Date.self, forKey: .cloudReceivedAt)
        savedAt = try c.decodeIfPresent(Date.self, forKey: .savedAt) ?? Date()
        odometerKM = try c.decodeIfPresent(Double.self, forKey: .odometerKM)
        outsideTemperatureC = try c.decodeIfPresent(Double.self, forKey: .outsideTemperatureC)
        insideTemperatureC = try c.decodeIfPresent(Double.self, forKey: .insideTemperatureC)
        auxiliaryBatteryPercent = try c.decodeIfPresent(Double.self, forKey: .auxiliaryBatteryPercent)
        vehicleCount = try c.decodeIfPresent(Int.self, forKey: .vehicleCount)
        auxiliaryHistoryPercents = try c.decodeIfPresent([Double?].self, forKey: .auxiliaryHistoryPercents) ?? []
        chargingAdded = try c.decodeIfPresent(String.self, forKey: .chargingAdded)
        chargingRemaining = try c.decodeIfPresent(String.self, forKey: .chargingRemaining)
        chargingPower = try c.decodeIfPresent(String.self, forKey: .chargingPower)
        chargingActive = try c.decodeIfPresent(Bool.self, forKey: .chargingActive) ?? false
        monthlyChargeText = try c.decodeIfPresent(String.self, forKey: .monthlyChargeText)
    }
}

enum VehicleWidgetSnapshotStore {    static func save(_ snapshot: VehicleWidgetSnapshot) {
        guard let defaults = UserDefaults(suiteName: VehicleWidgetSnapshot.appGroup),
              let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: VehicleWidgetSnapshot.storageKey)
    }

    static func load() -> VehicleWidgetSnapshot? {
        guard let data = UserDefaults(suiteName: VehicleWidgetSnapshot.appGroup)?
            .data(forKey: VehicleWidgetSnapshot.storageKey) else { return nil }
        return try? JSONDecoder().decode(VehicleWidgetSnapshot.self, from: data)
    }

    static func clear() {
        UserDefaults(suiteName: VehicleWidgetSnapshot.appGroup)?
            .removeObject(forKey: VehicleWidgetSnapshot.storageKey)
    }
}
