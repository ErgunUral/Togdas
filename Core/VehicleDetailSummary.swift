// Asistan "aracın detaylı durumu" özeti (saf mantık). Değerler çağıran taraf
// tarafından verilir; burada yalnızca biçimlendirilir. Eksik değer uydurulmaz:
// "bilinmiyor" olarak yazılır. Plaka ve VIN bu özete hiç girmez.

import Foundation

struct VehicleTire: Equatable {
    let position: String
    let pressurePSI: Double?
}

struct VehicleFacts: Equatable {
    var batteryPercent: Double?
    var rangeKM: Double?
    var charging: String?
    var isLocked: Bool?
    var openDoorCount: Int?
    var trunkOpen: Bool?
    var tires: [VehicleTire] = []
    var outsideTemperatureC: Double?
    var odometerKM: Double?
    var auxiliaryBatteryPercent: Double?
    var climateOn: Bool?
    var climateTargetC: Double?
    /// Verinin yaşı (saniye); bilinmiyorsa nil.
    var dataAgeSeconds: TimeInterval?
}

enum VehicleDetailSummary {
    static let unknown = "bilinmiyor"

    /// Sürücüye okunacak tam metin. Eksik alanlar ayrıca listelenir.
    static func text(_ facts: VehicleFacts) -> String {
        let rows = lines(facts)
        let body = rows.map { "\($0.title): \($0.value)." }.joined(separator: " ")
        let missing = rows.filter { $0.value == unknown }.map(\.title)
        var result = body
        if let age = facts.dataAgeSeconds {
            result += " Son veri \(ageText(age))."
        }
        if !missing.isEmpty {
            result += " Eksik bilgiler: \(missing.joined(separator: ", "))."
        }
        return result
    }

    /// Dil modeline verilecek yapılandırılmış girdi. Yalnızca bu satırları kullanmalı.
    static func modelPrompt(_ facts: VehicleFacts) -> String {
        lines(facts).map { "- \($0.title): \($0.value)" }.joined(separator: "\n")
    }

    static func lines(_ f: VehicleFacts) -> [(title: String, value: String)] {
        var rows: [(String, String)] = []
        rows.append(("Batarya", f.batteryPercent.map { "yüzde \(Int($0.rounded()))" } ?? unknown))
        rows.append(("Menzil", f.rangeKM.map { "\(Int($0.rounded())) kilometre" } ?? unknown))
        rows.append(("Şarj", f.charging ?? unknown))
        rows.append(("Kilit", f.isLocked.map { $0 ? "kilitli" : "açık" } ?? unknown))
        rows.append(("Kapılar", f.openDoorCount.map { $0 == 0 ? "hepsi kapalı" : "\($0) kapı açık" } ?? unknown))
        rows.append(("Bagaj", f.trunkOpen.map { $0 ? "açık" : "kapalı" } ?? unknown))
        if f.tires.isEmpty {
            rows.append(("Lastikler", unknown))
        } else {
            let parts = f.tires.map { tire in
                "\(tire.position) \(tire.pressurePSI.map { TurkishFormat.decimal($0, digits: 1) } ?? "—") PSI"
            }
            rows.append(("Lastikler", parts.joined(separator: ", ")))
        }
        rows.append(("12 V akü", f.auxiliaryBatteryPercent.map { "yüzde \(Int($0.rounded()))" } ?? unknown))
        rows.append(("Dış sıcaklık", f.outsideTemperatureC.map { "\(TurkishFormat.decimal($0, digits: 1)) derece" } ?? unknown))
        rows.append(("Kilometre", f.odometerKM.map { "\(Int($0.rounded())) kilometre" } ?? unknown))
        let climate: String
        switch f.climateOn {
        case .some(true):
            climate = f.climateTargetC.map { "açık, hedef \(TurkishFormat.decimal($0, digits: 1)) derece" } ?? "açık"
        case .some(false): climate = "kapalı"
        case .none: climate = unknown
        }
        rows.append(("Klima", climate))
        return rows
    }

    private static func ageText(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        if s < 60 { return "az önce" }
        if s < 3_600 { return "\(s / 60) dakika önce" }
        return "\(s / 3_600) saat önce"
    }
}

enum AssistantDetailQuery {
    /// "aracın durumunu detaylı anlat", "tüm bilgileri söyle" gibi sorgular.
    static func isDetailQuery(_ raw: String) -> Bool {
        let text = VoiceCommandParser.normalize(raw)
        return text.contains("detayli") || text.contains("tum bilgi") || text.contains("hepsini")
            || text.contains("durumunu anlat") || text.contains("her seyi")
    }
}
