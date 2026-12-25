import Foundation

struct WatchSnapshot: Codable {
    let vin: String
    let vehicleName: String
    let locked: Bool?
    let doorCount: Int
    let openDoors: Int
    let trunkAjar: Bool?
    let powerState: Int?
    let ready: Bool
    let bleState: String
    let updatedAt: TimeInterval
    /// Telefonun API yanıtını aldığı an; araç telemetrisi `updatedAt` değerinden ayrıdır.
    let cloudReceivedAt: TimeInterval?
    let telemetryAge: TimeInterval?
    /// Togg bulut telemetrisi. Sunucu döndürmediyse nil; saat 0 göstermez.
    let batteryPercent: Double?
    let rangeKM: Double?
    let outsideTemperatureC: Double?
    /// Kabin sıcaklığı (bulut). Sunucu döndürmediyse nil; saat 0 göstermez.
    let insideTemperatureC: Double?
    let auxiliaryBatteryPercent: Double?
    let odometerKM: Double?
    /// Ham sunucu değeri ("Charging" vb.); saat yalnızca "charging" eşleşmesine rozet basar.
    let chargingState: String?
    /// Panodaki yakınlık otomasyonu ayarı; saatte yalnızca durum gösterilir.
    let proximityEnabled: Bool
    /// Yakın/uzak RSSI kalibrasyonu tamamlandı mı; hassas ölçüm taşımaz.
    let proximityCalibrated: Bool?
    /// Telefon oturumu sessizce yeniden kuruyorsa saat "yeniden bağlanıyor" der.
    let recovering: Bool?
    /// iPhone'daki son komut sonucunun gösterim metni; 24 saatten eski
    /// kayıt iPhone tarafında süzülür (widget kuralı). VIN/içerik ayrıntısı
    /// yazılmaz; yalnız etiket + doğrulama durumu + saat.
    let lastCommandText: String?
    /// "Son görülme": BLE/bulut iletişiminin en yenisinin göreceli metni
    /// ("3 dakika önce · BLE"). Telefon tarafında `LastSeenSummary` ile
    /// üretilir; hiç iletişim yoksa nil (saat "—" gösterir, 0 yazmaz).
    let lastSeenText: String?
    /// Son BLE oturum kalitesinin tek satır özeti ("8 oturum · 2 zayıf ·
    /// ort −93 dBm"). Oturum kaydı yoksa nil.
    let sessionQualityText: String?
    /// Canlı şarj gözlemi: aktif oturum + kullanıcı hedefi. Saat, hedefe
    /// ulaşıldığında yerel bildirim/haptik üretir (oturum başına bir kez;
    /// dedupe anahtarı oturum başlangıcını içerir, VIN içermez).
    let chargingActive: Bool?
    let chargingTargetPercent: Int?
    let chargingStartedAt: TimeInterval?
    /// W5.1 komplikasyon alanları (hepsi opsiyonel; eski snapshot uyumlu).
    /// Son 15 dk'lık gözlemlenen şarj hızı (%/dk); ölçülemediyse nil.
    let chargingRatePerMinute: Double?
    /// En düşük lastik basıncı ve konumu ("Sol Arka"); veri yoksa nil.
    let tireMinPSI: Double?
    let tireMinPosition: String?
    /// Kullanıcı eşiğine göre iPhone'da hesaplanan düzey: "low" / "critical";
    /// eşik üstü nil (saat eşiği tahmin etmez).
    let tireMinSeverity: String?
    /// En yakın bitmemiş bakım: başlık + hedef km (kalan km saatte
    /// kilometreden hesaplanır; gecikme negatif kalan olarak görünür).
    let maintenanceTitle: String?
    let maintenanceDueKM: Double?
    /// Klima: yalnız sunucudan **doğrulanmış** durum (ack uygulandı değil).
    let climateOn: Bool?
    let climateStatusAt: TimeInterval?

    private enum CodingKeys: String, CodingKey {
        case vin, vehicleName, locked, doorCount, openDoors, trunkAjar, powerState
        case ready, bleState, updatedAt, cloudReceivedAt, telemetryAge
        case batteryPercent, rangeKM, outsideTemperatureC, insideTemperatureC
        case auxiliaryBatteryPercent, odometerKM, chargingState, proximityEnabled
        case proximityCalibrated
        case recovering, lastCommandText
        case lastSeenText, sessionQualityText
        case chargingActive, chargingTargetPercent, chargingStartedAt
        case chargingRatePerMinute, tireMinPSI, tireMinPosition, tireMinSeverity
        case maintenanceTitle, maintenanceDueKM, climateOn, climateStatusAt
    }

    init(vin: String, vehicleName: String, locked: Bool?, doorCount: Int, openDoors: Int,
         trunkAjar: Bool?, powerState: Int?, ready: Bool, bleState: String,
         updatedAt: TimeInterval, cloudReceivedAt: TimeInterval? = nil,
         telemetryAge: TimeInterval?,
         batteryPercent: Double?, rangeKM: Double?, outsideTemperatureC: Double?,
         insideTemperatureC: Double? = nil,
         auxiliaryBatteryPercent: Double? = nil, odometerKM: Double? = nil,
         chargingState: String? = nil, proximityEnabled: Bool = false,
         proximityCalibrated: Bool? = nil,
         recovering: Bool? = nil, lastCommandText: String? = nil,
         lastSeenText: String? = nil, sessionQualityText: String? = nil,
         chargingActive: Bool? = nil, chargingTargetPercent: Int? = nil,
         chargingStartedAt: TimeInterval? = nil,
         chargingRatePerMinute: Double? = nil,
         tireMinPSI: Double? = nil, tireMinPosition: String? = nil,
         tireMinSeverity: String? = nil,
         maintenanceTitle: String? = nil, maintenanceDueKM: Double? = nil,
         climateOn: Bool? = nil, climateStatusAt: TimeInterval? = nil) {
        self.chargingRatePerMinute = chargingRatePerMinute
        self.tireMinPSI = tireMinPSI
        self.tireMinPosition = tireMinPosition
        self.tireMinSeverity = tireMinSeverity
        self.maintenanceTitle = maintenanceTitle
        self.maintenanceDueKM = maintenanceDueKM
        self.climateOn = climateOn
        self.climateStatusAt = climateStatusAt
        self.vin = vin
        self.vehicleName = vehicleName
        self.locked = locked
        self.doorCount = doorCount
        self.openDoors = openDoors
        self.trunkAjar = trunkAjar
        self.powerState = powerState
        self.ready = ready
        self.bleState = bleState
        self.updatedAt = updatedAt
        self.cloudReceivedAt = cloudReceivedAt
        self.telemetryAge = telemetryAge
        self.batteryPercent = batteryPercent
        self.rangeKM = rangeKM
        self.outsideTemperatureC = outsideTemperatureC
        self.insideTemperatureC = insideTemperatureC
        self.auxiliaryBatteryPercent = auxiliaryBatteryPercent
        self.odometerKM = odometerKM
        self.chargingState = chargingState
        self.proximityEnabled = proximityEnabled
        self.proximityCalibrated = proximityCalibrated
        self.recovering = recovering
        self.lastCommandText = lastCommandText
        self.lastSeenText = lastSeenText
        self.sessionQualityText = sessionQualityText
        self.chargingActive = chargingActive
        self.chargingTargetPercent = chargingTargetPercent
        self.chargingStartedAt = chargingStartedAt
    }

    init(from decoder: Decoder) throws {        let c = try decoder.container(keyedBy: CodingKeys.self)
        vin = try c.decode(String.self, forKey: .vin)
        vehicleName = try c.decode(String.self, forKey: .vehicleName)
        locked = try c.decodeIfPresent(Bool.self, forKey: .locked)
        doorCount = try c.decodeIfPresent(Int.self, forKey: .doorCount) ?? 0
        openDoors = try c.decodeIfPresent(Int.self, forKey: .openDoors) ?? 0
        trunkAjar = try c.decodeIfPresent(Bool.self, forKey: .trunkAjar)
        powerState = try c.decodeIfPresent(Int.self, forKey: .powerState)
        ready = try c.decodeIfPresent(Bool.self, forKey: .ready) ?? false
        bleState = try c.decodeIfPresent(String.self, forKey: .bleState) ?? ""
        updatedAt = try c.decodeIfPresent(TimeInterval.self, forKey: .updatedAt) ?? 0
        cloudReceivedAt = try c.decodeIfPresent(TimeInterval.self, forKey: .cloudReceivedAt)
        telemetryAge = try c.decodeIfPresent(TimeInterval.self, forKey: .telemetryAge)
        batteryPercent = try c.decodeIfPresent(Double.self, forKey: .batteryPercent)
        rangeKM = try c.decodeIfPresent(Double.self, forKey: .rangeKM)
        outsideTemperatureC = try c.decodeIfPresent(Double.self, forKey: .outsideTemperatureC)
        insideTemperatureC = try c.decodeIfPresent(Double.self, forKey: .insideTemperatureC)
        auxiliaryBatteryPercent = try c.decodeIfPresent(Double.self, forKey: .auxiliaryBatteryPercent)
        odometerKM = try c.decodeIfPresent(Double.self, forKey: .odometerKM)
        chargingState = try c.decodeIfPresent(String.self, forKey: .chargingState)
        proximityEnabled = try c.decodeIfPresent(Bool.self, forKey: .proximityEnabled) ?? false
        proximityCalibrated = try c.decodeIfPresent(Bool.self, forKey: .proximityCalibrated)
        recovering = try c.decodeIfPresent(Bool.self, forKey: .recovering)
        lastCommandText = try c.decodeIfPresent(String.self, forKey: .lastCommandText)
        lastSeenText = try c.decodeIfPresent(String.self, forKey: .lastSeenText)
        sessionQualityText = try c.decodeIfPresent(String.self, forKey: .sessionQualityText)
        chargingActive = try c.decodeIfPresent(Bool.self, forKey: .chargingActive)
        chargingTargetPercent = try c.decodeIfPresent(Int.self, forKey: .chargingTargetPercent)
        chargingStartedAt = try c.decodeIfPresent(TimeInterval.self, forKey: .chargingStartedAt)
        chargingRatePerMinute = try c.decodeIfPresent(Double.self, forKey: .chargingRatePerMinute)
        tireMinPSI = try c.decodeIfPresent(Double.self, forKey: .tireMinPSI)
        tireMinPosition = try c.decodeIfPresent(String.self, forKey: .tireMinPosition)
        tireMinSeverity = try c.decodeIfPresent(String.self, forKey: .tireMinSeverity)
        maintenanceTitle = try c.decodeIfPresent(String.self, forKey: .maintenanceTitle)
        maintenanceDueKM = try c.decodeIfPresent(Double.self, forKey: .maintenanceDueKM)
        climateOn = try c.decodeIfPresent(Bool.self, forKey: .climateOn)
        climateStatusAt = try c.decodeIfPresent(TimeInterval.self, forKey: .climateStatusAt)
    }
}

// MARK: - Complication köprüsü ve gönderim darboğazı parmak izleri

extension WatchSnapshot {
    /// Complication app group'una yazılacak VIN'siz kopya. İlke iPhone
    /// widget deposuyla aynıdır ("VIN bu depoya yazılmaz"): complication
    /// yalnız gösterim verisi taşır, VIN gerekmez ve ekranda gösterilmez.
    /// Saat uygulamasının kendi cache'i (`WatchLink`, standart UserDefaults)
    /// gerçek VIN'i korur — komut isteği eşleştirmesi ona ihtiyaç duyar.
    var complicationCopy: WatchSnapshot {
        WatchSnapshot(vin: "", vehicleName: vehicleName, locked: locked,
                      doorCount: doorCount, openDoors: openDoors, trunkAjar: trunkAjar,
                      powerState: powerState, ready: ready, bleState: bleState,
                      updatedAt: updatedAt, cloudReceivedAt: cloudReceivedAt,
                      telemetryAge: telemetryAge,
                      batteryPercent: batteryPercent, rangeKM: rangeKM,
                      outsideTemperatureC: outsideTemperatureC,
                      insideTemperatureC: insideTemperatureC,
                      auxiliaryBatteryPercent: auxiliaryBatteryPercent,
                      odometerKM: odometerKM, chargingState: chargingState,
                      proximityEnabled: proximityEnabled, proximityCalibrated: proximityCalibrated,
                      recovering: recovering,
                      lastCommandText: lastCommandText,
                      lastSeenText: lastSeenText,
                      sessionQualityText: sessionQualityText,
                      chargingActive: chargingActive,
                      chargingTargetPercent: chargingTargetPercent,
                      chargingStartedAt: chargingStartedAt,
                      chargingRatePerMinute: chargingRatePerMinute,
                      tireMinPSI: tireMinPSI, tireMinPosition: tireMinPosition,
                      tireMinSeverity: tireMinSeverity,
                      maintenanceTitle: maintenanceTitle, maintenanceDueKM: maintenanceDueKM,
                      climateOn: climateOn, climateStatusAt: climateStatusAt)
    }
}

extension WatchSnapshot {
    /// Saate gönderim kararında kullanılan gösterim parmak izi.
    /// Zaman damgaları (`updatedAt`, `telemetryAge`) bilinçli dışarıda:
    /// sürekli değişirler ve darboğaz kararını sürüklerler.
    var displayFingerprint: String {
        var parts: [String] = []
        parts.append(vin)
        parts.append(vehicleName)
        parts.append(locked.map { String($0) } ?? "n")
        parts.append(String(doorCount))
        parts.append(String(openDoors))
        parts.append(trunkAjar.map { String($0) } ?? "n")
        parts.append(powerState.map { String($0) } ?? "n")
        parts.append(String(ready))
        parts.append(bleState)
        parts.append(batteryPercent.map { String($0) } ?? "n")
        parts.append(rangeKM.map { String($0) } ?? "n")
        parts.append(outsideTemperatureC.map { String($0) } ?? "n")
        parts.append(insideTemperatureC.map { String($0) } ?? "n")
        parts.append(auxiliaryBatteryPercent.map { String($0) } ?? "n")
        parts.append(odometerKM.map { String($0) } ?? "n")
        parts.append(chargingState ?? "n")
        parts.append(String(proximityEnabled))
        parts.append(proximityCalibrated.map { String($0) } ?? "n")
        parts.append(recovering.map { String($0) } ?? "n")
        parts.append(lastCommandText ?? "n")
        parts.append(lastSeenText ?? "n")
        parts.append(sessionQualityText ?? "n")
        parts.append(chargingActive.map { String($0) } ?? "n")
        parts.append(chargingTargetPercent.map { String($0) } ?? "n")
        parts.append(chargingRatePerMinute.map { String(format: "%.3f", $0) } ?? "n")
        parts.append(tireMinPSI.map { String($0) } ?? "n")
        parts.append(tireMinPosition ?? "n")
        parts.append(tireMinSeverity ?? "n")
        parts.append(maintenanceTitle ?? "n")
        parts.append(maintenanceDueKM.map { String($0) } ?? "n")
        parts.append(climateOn.map { String($0) } ?? "n")
        return parts.joined(separator: "|")
    }

    /// Darboğaza takılmadan hemen gönderilmesini gerektiren alanların
    /// parmak izi: bağlantı/komut durumu anında gitmeli.
    var importantFingerprint: String {
        var parts: [String] = []
        parts.append(String(ready))
        parts.append(bleState)
        parts.append(lastCommandText ?? "n")
        parts.append(recovering.map { String($0) } ?? "n")
        // Kilit durumu "bilinmiyor → biliniyor" geçişi anında gitmeli.
        // Aksi halde bağlantı kurulduğunda telemetri yokken giden snapshot
        // (telemetryAge=nil) saatte yapışır: düzeltici güncelleme 30 sn
        // darboğaza takılır, sonra da parmak izi değerler sabitlenince
        // hiç değişmez → saat "eski / süre bilinmiyor" gösterir.
        parts.append(locked.map { String($0) } ?? "unknown")
        // Şarj başlangıcı/bitişi saatte anında görünmeli: kartın açılıp
        // kapanması 30 sn darboğaza takılırsa "şarj bitti ama saat hâlâ
        // şarjda gösteriyor" durumu oluşur.
        parts.append(chargingActive.map { String($0) } ?? "n")
        return parts.joined(separator: "|")
    }
}

extension WatchSnapshot {
    /// Saatte gösterilen verinin "bayat" sayılma eşiği. Saat uygulaması
    /// kendi tazelemesi için daha kısa eşik kullanır; complication bu
    /// süreden sonra veriyi "eski" olarak işaretler.
    static let staleAfter: TimeInterval = 3_600

    static func isStale(updatedAt: TimeInterval?, now: Date = Date(),
                        after: TimeInterval = staleAfter) -> Bool {
        guard let updatedAt else { return true }
        return now.timeIntervalSince1970 - updatedAt > after
    }
}


/// Saatten gelen yakınlık otomasyonu anahtar isteği: **araç komutu
/// değildir** — yaklaşma/uzaklaşma otomasyonunun uygulama içi anahtarı
/// yönetilir. BLE READY/telemetri şartı istemez; açmak hiçbir komut
/// göndermez, yalnız gelecekteki otomatik kararları etkinleştirir.
/// Metinler VIN içermez (gizlilik invariant'ı).
/// Klima hedef sıcaklığı: telefon ve saat aynı aralık ve adımı kullanır.
/// Cihaz kaydı (2026-12-22): saat 16–28 arası 2'şer adımla, telefon 0,5
/// adımla seçtiriyordu; telefonda 25 °C seçili iken saatte karşılık yoktu.
enum ClimateTargetScale {
    static let minimum = 16
    static let maximum = 30
    static let step = 1

    static var values: [Int] { Array(stride(from: minimum, through: maximum, by: step)) }

    /// Değeri tam derece yapıp aralığa sıkıştırır.
    static func clamped(_ value: Double) -> Double {
        min(Double(maximum), max(Double(minimum), value.rounded()))
    }
}

enum WatchProximityAutomationAction: Equatable {
    case enable, disable

    /// Saat kanalındaki eylem adından çözümleme; bilinmeyen eylem nil.
    static func parse(_ raw: String) -> WatchProximityAutomationAction? {
        switch raw {
        case "proximityOn": return .enable
        case "proximityOff": return .disable
        default: return nil
        }
    }

    /// Saat kanalındaki eylem adı.
    var action: String { self == .enable ? "proximityOn" : "proximityOff" }

    /// Saatte onay diyaloğunda gösterilecek metin.
    var confirmationText: String {
        self == .enable
            ? "Yakınlık otomasyonu açılacak. Araç komutu göndermez; yaklaşma/uzaklaşma otomatik kararları etkinleşir."
            : "Yakınlık otomasyonu kapatılacak. Devam eden otomatik komut akışı durdurulur; araca komut gönderilmez."
    }

    /// Uygulama sonrası saat kanalına dönen dürüst yanıt metni.
    var resultText: String {
        self == .enable
            ? "Yakınlık otomasyonu açıldı; araç komutu gönderilmedi."
            : "Yakınlık otomasyonu kapatıldı; araca komut gönderilmedi."
    }
}
