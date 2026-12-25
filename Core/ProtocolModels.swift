import Foundation
import CryptoKit
import Security
import CoreFoundation

enum AppError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self { case .message(let text): return text }
    }
}

struct OAuthAttempt: Sendable {
    let state: String
    let verifier: String
    let createdAt: Date
    static let redirect = "superapp://prod/callback"

    init() throws {
        state = try Self.random()
        verifier = try Self.random()
        createdAt = Date()
    }

    init(state: String, verifier: String, createdAt: Date) {
        self.state = state
        self.verifier = verifier
        self.createdAt = createdAt
    }

    static func random() throws -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
            throw AppError.message("Güvenli giriş anahtarı üretilemedi.")
        }
        return base64URL(Data(bytes))
    }

    static func base64URL(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    var challenge: String { Self.base64URL(Data(SHA256.hash(data: Data(verifier.utf8)))) }

    func authorizationURL() throws -> URL {
        guard var url = URLComponents(string: "https://toggid.togg.cloud/auth/realms/toggid/protocol/openid-connect/auth") else {
            throw AppError.message("Giriş adresi oluşturulamadı.")
        }
        url.queryItems = [
            .init(name: "client_id", value: "super-app"),
            .init(name: "redirect_uri", value: Self.redirect),
            .init(name: "response_type", value: "code"),
            .init(name: "scope", value: "openid"),
            .init(name: "state", value: state),
            .init(name: "code_challenge", value: challenge),
            .init(name: "code_challenge_method", value: "S256")
        ]
        guard let authorizationURL = url.url else {
            throw AppError.message("Giriş adresi oluşturulamadı.")
        }
        return authorizationURL
    }

    func code(from url: URL, now: Date = Date()) throws -> String {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme == "superapp", parts.host == "prod", parts.path == "/callback",
              parts.port == nil, parts.user == nil, parts.password == nil, parts.fragment == nil,
              (0...600).contains(now.timeIntervalSince(createdAt)) else {
            throw AppError.message("Giriş dönüş adresi veya süresi geçersiz.")
        }
        let items = parts.queryItems ?? []
        func values(_ name: String) -> [String] { items.filter { $0.name == name }.compactMap(\.value) }
        guard values("state") == [state], items.filter({ $0.name == "state" }).count == 1 else {
            throw AppError.message("Giriş doğrulanamadı. Yeniden deneyin.")
        }
        guard !items.contains(where: { $0.name == "error" }) else {
            throw AppError.message("Togg ID giriş isteğini tamamlamadı.")
        }
        let codes = values("code")
        guard codes.count == 1, items.filter({ $0.name == "code" }).count == 1,
              !codes[0].isEmpty, codes[0].count <= 10000 else {
            throw AppError.message("Geçerli giriş kodu alınamadı.")
        }
        return codes[0]
    }
}

enum VehicleAccess: String, Equatable {
    case owner
    case shared
}

struct Vehicle: Identifiable, Equatable {
    let vin: String
    let name: String
    let plate: String
    let model: String
    let access: VehicleAccess
    /// Araç listesindeki boya adı. `VehicleInfo.color`'dan önceliklidir; PII değil.
    let color: String
    let vehicleColor: String
    let edition: String
    var id: String { vin }
    var title: String { !name.isEmpty ? name : (!model.isEmpty ? model : "Togg") }
    var isShared: Bool { access == .shared }

    init(
        vin: String,
        name: String,
        plate: String,
        model: String,
        access: VehicleAccess,
        color: String = "",
        vehicleColor: String = "",
        edition: String = ""
    ) {
        self.vin = vin
        self.name = name
        self.plate = plate
        self.model = model
        self.access = access
        self.color = color
        self.vehicleColor = vehicleColor
        self.edition = edition
    }

    static func parse(_ data: Data) throws -> [Vehicle] {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["ownedVins"] is [Any] || json["friendVins"] is [Any] else {
            throw AppError.message("Araç listesi beklenen biçimde değil.")
        }
        var seen = Set<String>()
        var vehicles: [Vehicle] = []
        for (key, access) in [("ownedVins", VehicleAccess.owner), ("friendVins", .shared)] {
            for item in json[key] as? [Any] ?? [] {
                let fields = item as? [String: Any] ?? ["vin": item]
                let vin = fields["vin"] as? String ?? fields["vinNumber"] as? String ?? ""
                guard vin.range(of: "^[A-HJ-NPR-Z0-9]{17}$", options: .regularExpression) != nil,
                      seen.insert(vin).inserted else { continue }
                func text(_ key: String) -> String {
                    (fields[key] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                }
                vehicles.append(Vehicle(
                    vin: vin,
                    name: text("name"),
                    plate: text("plateNumber"),
                    model: text("model"),
                    access: access,
                    color: text("color"),
                    vehicleColor: text("vehicleColor"),
                    edition: text("edition")
                ))
            }
        }
        return vehicles
    }
}

enum FormEncoding {
    static func data(_ fields: [String: String]) -> Data {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return Data(fields.sorted { $0.key < $1.key }.map {
            "\($0.key.addingPercentEncoding(withAllowedCharacters: allowed)!)=\($0.value.addingPercentEncoding(withAllowedCharacters: allowed)!)"
        }.joined(separator: "&").utf8)
    }
}

enum TirePosition: String, CaseIterable, Equatable {
    case frontLeft, frontRight, rearLeft, rearRight

    var title: String {
        switch self {
        case .frontLeft: return "Sol Ön"
        case .frontRight: return "Sağ Ön"
        case .rearLeft: return "Sol Arka"
        case .rearRight: return "Sağ Arka"
        }
    }
}

struct TireReading: Equatable {
    let position: TirePosition
    let pressurePSI: Double?
    let temperatureC: Double?
}

struct WindowPosition: Identifiable, Equatable {
    enum Position: String, CaseIterable {
        case frontLeft, frontRight, rearLeft, rearRight

        var id: String { rawValue }

        var title: String {
            switch self {
            case .frontLeft: return "Sol ön"
            case .frontRight: return "Sağ ön"
            case .rearLeft: return "Sol arka"
            case .rearRight: return "Sağ arka"
            }
        }
    }

    let position: Position
    let percent: Double
    let isApproximate: Bool

    var id: String { position.id }
}

struct VehicleTelemetry {
    let batteryPercent: Double?
    let rangeKM: Double?
    /// Aracın kalan internet (veri) kotası, yüzde. Yanıtta `dataVolume` (doğrulandı: %84).
    let dataRemainingPercent: Double?
    let auxiliaryBatteryPercent: Double?
    let chargingState: String?
    let vehicleUpdatedAt: Date?
    let odometerKM: Double?
    let outsideTemperatureC: Double?
    let insideTemperatureC: Double?
    let brakeWarning: Bool?
    let engineWarning: Bool?
    let driveMode: String?
    /// Anlık araç hızı; API sağlamazsa nil kalır ve tahmin edilmez.
    let currentSpeedKPH: Double?
    let latitude: Double?
    let longitude: Double?
    let tirePressureAvailable: Bool
    let tires: [TireReading]

    var coordinateText: String? {
        guard let latitude, let longitude else { return nil }
        return String(
            format: "%.5f, %.5f",
            locale: Locale(identifier: "en_US_POSIX"),
            latitude,
            longitude
        )
    }

    var driveModeText: String? {
        guard let driveMode else { return nil }
        switch driveMode.uppercased() {
        case "DRIVEMODE_COMFORT": return "Konfor"
        default:
            let cleaned = driveMode.replacingOccurrences(of: "DRIVEMODE_", with: "")
            return cleaned.isEmpty ? driveMode : cleaned.capitalized(with: Locale(identifier: "tr_TR"))
        }
    }

    init(data: Data) throws {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let telemetry = root["telemetry"] as? [String: Any] else {
            throw AppError.message("Araç telemetrisi beklenen biçimde değil.")
        }
        func value(_ path: [String]) -> Any? {
            var current: Any = telemetry
            for key in path {
                guard let next = (current as? [String: Any])?[key] else { return nil }
                current = next
            }
            return current
        }
        func number(_ path: [String], range: ClosedRange<Double>) -> Double? {
            guard let raw = value(path) as? NSNumber, CFGetTypeID(raw) != CFBooleanGetTypeID() else { return nil }
            let result = raw.doubleValue
            return result.isFinite && range.contains(result) ? result : nil
        }
        func boolean(_ path: [String]) -> Bool? {
            if let raw = value(path) as? NSNumber, CFGetTypeID(raw) == CFBooleanGetTypeID() {
                return raw.boolValue
            }
            if let text = value(path) as? String {
                switch text.lowercased() {
                case "true": return true
                case "false": return false
                default: return nil
                }
            }
            return nil
        }
        batteryPercent = number(["battery", "content", "batteryStateOfCharge", "batteryStateOfChargeValue"], range: 0...100)
        rangeKM = number(["vehicleRange", "content", "estRange", "range"], range: 0...Double.greatestFiniteMagnitude)
        // `dataVolume` API yanıtının KÖKÜNDE (telemetry dışında) gelir; doğrulandı (%84).
        dataRemainingPercent = (root["dataVolume"] as? NSNumber).flatMap { raw in
            CFGetTypeID(raw) != CFBooleanGetTypeID() && (0...100).contains(raw.doubleValue) ? raw.doubleValue : nil
        }
        // 12 V akü API'de iç içe nesne olarak gelir; düz sayı biçimini de destekle.
        auxiliaryBatteryPercent =
            number(["batteryPowerStatus", "batteryPowerStatusContent", "lowVoltageStateOfChargeValue", "lowVoltageStateOfChargeValue"], range: 0...100)
            ?? number(["batteryPowerStatus", "batteryPowerStatusContent", "lowVoltageStateOfChargeValue"], range: 0...100)
        let charging = value(["obcState", "content", "chargeMode", "chargeModeEnumValue"]) as? String
        chargingState = charging?.isEmpty == false ? charging : nil
        if let raw = value(["updatedOn"]) as? String {
            vehicleUpdatedAt = VehicleTelemetry.date(from: raw)
        } else {
            vehicleUpdatedAt = nil
        }
        // Sayaç metre cinsinden gelir; ekranda kilometre gösterilir.
        let odometerMeters = number(
            ["odometerStatus", "odometerStatusContent", "odometer", "odometerValue"],
            range: 0...2_000_000_000
        ) ?? number(
            ["odometerStatus", "content", "odometer", "odometerValue"],
            range: 0...2_000_000_000
        )
        odometerKM = odometerMeters.map { $0 / 1000 }
        outsideTemperatureC = number(
            ["odometerStatus", "odometerStatusContent", "outsideTemp", "outsideTempValue"],
            range: -60...80
        ) ?? number(
            ["odometerStatus", "content", "outsideTemp", "outsideTempValue"],
            range: -60...80
        )
        insideTemperatureC = number(
            ["odometerStatus", "odometerStatusContent", "insideTemp", "insideTempValue"],
            range: -60...80
        ) ?? number(
            ["odometerStatus", "content", "insideTemp", "insideTempValue"],
            range: -60...80
        )
        brakeWarning = boolean(["breakWarning"])
        engineWarning = boolean(["engineWarning"])
        let mode = value(["driveMode", "content", "driveModeState", "driveMode"]) as? String
        driveMode = mode?.isEmpty == false ? mode : nil
        // Yalnız açık hız alanlarını okur. Alan yoksa GPS'ten veya ortalama hızdan
        // anlık değer türetmeyiz; böylece gösterilen hızın kaynağı nettir.
        currentSpeedKPH = number(["speed"], range: 0...400)
            ?? number(["vehicleSpeed"], range: 0...400)
            ?? number(["vehicleSpeed", "content", "speed", "speedValue"], range: 0...400)
            ?? number(["speed", "content", "speedValue"], range: 0...400)
        latitude = number(["location", "content", "latitude", "latitudeValue"], range: -90...90)
        longitude = number(["location", "content", "longitude", "longitudeValue"], range: -180...180)

        let readings = TirePosition.allCases.map { position -> TireReading in
            let pressureKPa = number(
                ["tirePressure", "content", position.rawValue, position.rawValue + "Value"],
                range: 0...1_000
            )
            let temperature = number(
                ["tireTemperature", "tireTemperatureContent",
                 position.rawValue + "TireTemp", position.rawValue + "TireTempValue"],
                range: -60...150
            )
            return TireReading(
                position: position,
                pressurePSI: pressureKPa.map { $0 / 6.894757293168 },
                temperatureC: temperature
            )
        }
        tires = readings
        tirePressureAvailable = readings.contains { $0.pressurePSI != nil }
    }

    fileprivate static func windowPositions(root: [String: Any]) -> [WindowPosition] {
        let rootKeys = [
            "windowPosition", "windowPositions", "windowStatus", "windowStatusContent",
            "windows", "windowsContent", "camPosition", "camPositions",
            "vehicleInfo", "vehicleStatus", "vehicleStatusContent",
            "bodyStatus", "bodyStatusContent"
        ]
        let positionKeys: [WindowPosition.Position: [String]] = [
            .frontLeft: ["frontLeft", "frontLeftWindow", "frontLeftWindowPosition", "leftFront", "leftFrontWindow"],
            .frontRight: ["frontRight", "frontRightWindow", "frontRightWindowPosition", "rightFront", "rightFrontWindow"],
            .rearLeft: ["rearLeft", "rearLeftWindow", "rearLeftWindowPosition", "leftRear", "leftRearWindow"],
            .rearRight: ["rearRight", "rearRightWindow", "rearRightWindowPosition", "rightRear", "rightRearWindow"]
        ]
        let valueKeys = ["percent", "percentage", "positionPercent", "windowPositionPercent", "value", "position"]

        func value(at path: [String]) -> Any? {
            var current: Any = root
            for key in path {
                guard let dictionary = current as? [String: Any],
                      let next = dictionary[key]
                        ?? dictionary.first(where: { $0.key.caseInsensitiveCompare(key) == .orderedSame })?.value
                else { return nil }
                current = next
            }
            return current
        }

        func percent(_ raw: Any?) -> Double? {
            if let number = raw as? NSNumber,
               CFGetTypeID(number) != CFBooleanGetTypeID() {
                let value = number.doubleValue
                return value.isFinite && (0...100).contains(value) ? value : nil
            }
            if let text = raw as? String,
               let value = Double(text.replacingOccurrences(of: ",", with: ".")) {
                return value.isFinite && (0...100).contains(value) ? value : nil
            }
            return nil
        }

        return WindowPosition.Position.allCases.compactMap { position in
            var paths: [[String]] = []
            for rootKey in rootKeys {
                for positionKey in positionKeys[position] ?? [] {
                    paths.append([rootKey, positionKey])
                    paths.append(contentsOf: valueKeys.map { [rootKey, positionKey, $0] })
                    paths.append(["telemetry", rootKey, positionKey])
                    paths.append(contentsOf: valueKeys.map { ["telemetry", rootKey, positionKey, $0] })
                }
            }
            guard let value = paths.compactMap({ percent(value(at: $0)) }).first else { return nil }
            return WindowPosition(position: position, percent: value, isApproximate: true)
        }
    }

    private static func date(from string: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: string) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: string)
    }
}

extension VehicleTelemetry {
    /// Tüm alanları tipli olarak veren yardımcı kurucu. Sunucu yanıtı ayrıştırma
    /// `init(data:)`'ta kalır; bu kurucu testler ve sahte/pasif özet verisi için.
    init(
        batteryPercent: Double? = nil,
        rangeKM: Double? = nil,
        dataRemainingPercent: Double? = nil,
        auxiliaryBatteryPercent: Double? = nil,
        chargingState: String? = nil,
        vehicleUpdatedAt: Date? = nil,
        odometerKM: Double? = nil,
        outsideTemperatureC: Double? = nil,
        insideTemperatureC: Double? = nil,
        brakeWarning: Bool? = nil,
        engineWarning: Bool? = nil,
        driveMode: String? = nil,
        currentSpeedKPH: Double? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        tirePressureAvailable: Bool = false,
        tires: [TireReading] = []
    ) {
        self.batteryPercent = batteryPercent
        self.rangeKM = rangeKM
        self.dataRemainingPercent = dataRemainingPercent
        self.auxiliaryBatteryPercent = auxiliaryBatteryPercent
        self.chargingState = chargingState
        self.vehicleUpdatedAt = vehicleUpdatedAt
        self.odometerKM = odometerKM
        self.outsideTemperatureC = outsideTemperatureC
        self.insideTemperatureC = insideTemperatureC
        self.brakeWarning = brakeWarning
        self.engineWarning = engineWarning
        self.driveMode = driveMode
        self.currentSpeedKPH = currentSpeedKPH
        self.latitude = latitude
        self.longitude = longitude
        self.tirePressureAvailable = tirePressureAvailable
        self.tires = tires
    }

    /// Son bilinen bulut özetinden gösterim amaçlı telemetri kopyası.
    ///
    /// Neden gerekli: soğuk başlıkta pano ağ yanıtından önce önbellekteki son
    /// değeri gösterir. Önbellek yalnızca özet alanları tuttuğu için lastik,
    /// kapı ve konum alanları `nil`/boş kalır; bunlar taze veri gelir gibi
    /// davranmaz, uyarı da üretmez.
    init(summary: CloudSnapshot) {
        self.init(
            batteryPercent: summary.batteryPercent,
            rangeKM: summary.rangeKM,
            dataRemainingPercent: summary.dataRemainingPercent,
            auxiliaryBatteryPercent: summary.auxiliaryBatteryPercent,
            chargingState: summary.chargingState,
            vehicleUpdatedAt: summary.updatedAt,
            odometerKM: summary.odometerKM,
            outsideTemperatureC: summary.outsideTemperatureC
        )
    }
}

/// Araç bilgisi yanıtındaki ek ayrıntılar: yolculuk özetleri, batarya sağlığı,
/// lastik sıcaklıkları ve araç kimliği. Yalnız sayı/metin alanlarını okur;
/// VIN, konum ve kişisel veri bu yapıya girmez.
struct VehicleExtras {
    struct Trip {
        let distance: Double?
        let avgSpeed: Double?
        let avgConsumption: Double?
        let durationMinutes: Int?
        /// Sunucunun yolculuk kaydını güncellediği an (`updatedOn`).
        var updatedAt: Date? = nil
    }

    let currentTrip: Trip?
    let lastChargeTrip: Trip?
    let batteryTotalEnergy: Double?
    let batteryCycle: Double?
    let batteryTemperature: Double?
    /// Sıra: ön sol, ön sağ, arka sol, arka sağ.
    let tireTemperatures: [Double?]
    let windowPositions: [WindowPosition]
    let manufacture: String?
    let model: String?
    let year: String?
    let color: String?
    let softwareVersion: String?

    init?(data: Data) {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }

        func number(_ path: [String]) -> Double? {
            var current: Any = root
            for key in path {
                guard let next = (current as? [String: Any])?[key] else { return nil }
                current = next
            }
            guard let raw = current as? NSNumber, CFGetTypeID(raw) != CFBooleanGetTypeID() else { return nil }
            let value = raw.doubleValue
            return value.isFinite ? value : nil
        }
        func text(_ path: [String]) -> String? {
            var current: Any = root
            for key in path {
                guard let next = (current as? [String: Any])?[key] else { return nil }
                current = next
            }
            guard let value = current as? String, !value.isEmpty else { return nil }
            return value
        }
        func tripUpdatedAt(_ key: String) -> Date? {
            guard let raw = ((root["lastTripInfo"] as? [String: Any])?[key] as? [String: Any])?["updatedOn"] as? String else {
                return nil
            }
            let fractional = ISO8601DateFormatter()
            fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            return fractional.date(from: raw) ?? ISO8601DateFormatter().date(from: raw)
        }
        func trip(_ key: String) -> Trip? {
            let base = ["lastTripInfo", key]
            // Mesafe API'de metre cinsinden (103164 = 103,2 km; doğrulandı).
            let rawDistance = number(base + ["distance"])
            let speed = number(base + ["avgSpeed"])
            let consumption = number(base + ["avgConsumptions"])
            let hours = number(base + ["duration", "hours"])
            let minutes = number(base + ["duration", "minutes"])
            guard rawDistance != nil || speed != nil || consumption != nil || hours != nil || minutes != nil else {
                return nil
            }
            let total = hours.map { Int($0) * 60 + Int(minutes ?? 0) } ?? minutes.map { Int($0) }
            let normalizedDistance = rawDistance.map { $0 / 1000 }

            // Güncel sürüşte mesafe, aynı API kaydındaki süre ve ortalama hızla
            // birlikte doğrulanmadan gösterilmez. Bu alan bazen geçmiş/kümülatif
            // değere dönebildiği için tek başına mesafe güvenilir kabul edilmez.
            if key == "myTrip" {
                // Mesafe yalnız süre ve ortalama hızla tutarlıysa gösterilir. Hız 0 ya da
                // eksikse (araç yeni çalıştı / durdu) mesafe gizlenir, süre ve tüketim
                // yine de gösterilir; tüm kart boşalmaz.
                let validatedDistance: Double?
                if let normalizedDistance, let speed, let total, total > 0, speed > 0 {
                    let expected = speed * Double(total) / 60
                    let lowerBound = max(0.5, expected * 0.1)
                    let upperBound = max(20, expected * 2.5)
                    validatedDistance = normalizedDistance >= lowerBound
                        && normalizedDistance <= upperBound
                        && normalizedDistance <= 1_000
                        ? normalizedDistance
                        : nil
                } else {
                    validatedDistance = nil
                }

                let hasAnything = validatedDistance != nil || speed != nil
                    || consumption != nil || total != nil
                guard hasAnything else { return nil }
                return Trip(
                    distance: validatedDistance,
                    avgSpeed: speed,
                    avgConsumption: consumption,
                    durationMinutes: total,
                    updatedAt: tripUpdatedAt(key)
                )
            }
            return Trip(
                distance: normalizedDistance,
                avgSpeed: speed,
                avgConsumption: consumption,
                durationMinutes: total
            )
        }

        // "Güncel sürüş" = API'deki myTrip. lastTripInfo.currentTrip bu araçta
        // birikmiş toplamdır (ör. 3 365 km / 103 sa) ve güncel yolculuğu temsil etmez.
        currentTrip = trip("myTrip")
        lastChargeTrip = trip("lastChargeTrip")
        batteryTotalEnergy = number(["telemetry", "battery", "content", "batteryTotalEnergy", "batteryTotalEnergyValue"])
        batteryCycle = number(["telemetry", "battery", "content", "cycle"])
        batteryTemperature = number(["telemetry", "battery", "content", "temperature"])
        let tireTemp = ["telemetry", "tireTemperature", "tireTemperatureContent"]
        tireTemperatures = [
            number(tireTemp + ["frontLeftTireTemp", "frontLeftTireTempValue"]),
            number(tireTemp + ["frontRightTireTemp", "frontRightTireTempValue"]),
            number(tireTemp + ["rearLeftTireTemp", "rearLeftTireTempValue"]),
            number(tireTemp + ["rearRightTireTemp", "rearRightTireTempValue"])
        ]
        windowPositions = VehicleTelemetry.windowPositions(root: root)
        manufacture = text(["manufacture"])
        model = text(["model"])
        year = text(["year"])
        color = text(["color"])
        softwareVersion = text(["versionInfo", "version"])
    }
}

