import Foundation

/// "Araç açık kaldı" uyarısı (özellik #1) — saf karar çekirdeği.
///
/// Akış (App katmanında): BLE bağlantısı koptuğu anda son imzalı durum
/// açık bir şey gösteriyorsa iOS'a `delay` sonrası için bildirim kurulur;
/// bağlantı geri gelir ya da kilit doğrulanırsa bekleyen bildirim iptal
/// edilir. Bildirimi iOS zamanlar: uygulama askıdayken de gelir.
///
/// Kurallar (invariant):
/// - **Komut göndermez.** Bildirime dokunmak uygulamayı açar; kilitleme
///   onay kapısından geçer.
/// - Bilinmeyen/eski durumda uyarı yok (yanlış alarm yerine susma):
///   son imzalı telemetri `maxTelemetryAge`'den eskiyse karar verilmez.
/// - Metinde VIN yok.
/// Kısayollar "Araç güvende mi?" cevabı (#12). Bilinmeyen/eski veride
/// `secured == nil`; otomasyon değeri temkinli tarafta `false` döner ama
/// cümle açıkça "bilinmiyor" der (uydurma "güvende" yok).
struct VehicleSecurityAnswer: Equatable {
    let secured: Bool?
    let text: String

    static let maxAge: TimeInterval = 24 * 3_600

    var automationValue: Bool { secured ?? false }

    static func make(locked: Bool?, openDoors: Int?, trunkOpen: Bool?, age: TimeInterval?) -> VehicleSecurityAnswer {
        guard let age, age >= 0, age <= maxAge, let locked else {
            return VehicleSecurityAnswer(secured: nil,
                                         text: "Araç güvenlik durumu bilinmiyor; son 24 saatte imzalı veri yok.")
        }
        var problems: [String] = []
        if let n = openDoors, n > 0 { problems.append(n == 1 ? "bir kapı açık" : "\(n) kapı açık") }
        if trunkOpen == true { problems.append("bagaj açık") }
        if !locked { problems.append("kilit açık") }
        let when = age < 120 ? "az önce" : (age < 3_600 ? "\(Int(age / 60)) dk önce"
                                                         : "\(Int(age / 3_600)) sa önce")
        if problems.isEmpty {
            let doorsNote = openDoors == nil ? " (kapı bilgisi yok)" : ""
            return VehicleSecurityAnswer(secured: true, text: "Araç kilitli\(doorsNote). Son bilinen durum \(when).")
        }
        return VehicleSecurityAnswer(secured: false,
                                     text: "Araç güvende değil: \(problems.joined(separator: ", ")). Son bilinen durum \(when).")
    }
}

enum LeftOpenPolicy {
    enum Reason: Equatable {
        case unlocked
        case doorsOpen(Int)
        case trunkOpen
    }

    /// Uzaklaşmadan sonra bildirim gecikmesi (araç ~60 sn'de bir oturumu
    /// kapatır; kısa kopmalar bu sürede yeniden bağlanıp iptal eder).
    static let delay: TimeInterval = 120
    /// Kararda kullanılabilecek en eski imzalı durum.
    static let maxTelemetryAge: TimeInterval = 600
    /// Bekleyen/teslim edilen bildirimin sabit kimliği (VIN içermez; tek
    /// araç seçili olduğundan aynı kimlik öncekinin yerini alır).
    static let notificationIdentifier = "toqdas.leftopen.v1"
    /// Bildirim düğmesi: uygulamayı açıp onay kapısını gösterir (komut göndermez).
    static let categoryIdentifier = "toqdas.leftopen.category"
    static let lockActionIdentifier = "toqdas.leftopen.lock"

    /// Açık kalan şeyler (öncelik: kapı > bagaj > kilit). Boş = uyarı yok.
    static func reasons(locked: Bool?, openDoors: Int, doorCount: Int, trunkAjar: Bool?,
                        telemetryAge: TimeInterval?) -> [Reason] {
        guard let age = telemetryAge, age >= 0, age <= maxTelemetryAge else { return [] }
        var out: [Reason] = []
        if doorCount > 0, openDoors > 0 { out.append(.doorsOpen(openDoors)) }
        if trunkAjar == true { out.append(.trunkOpen) }
        if locked == false { out.append(.unlocked) }
        return out
    }

    /// Yeni durum geldiğinde bekleyen uyarı iptal edilmeli mi? Yalnız
    /// her şeyin kapalı ve kilidin **doğrulanmış** olduğu durumda.
    static func isSecured(locked: Bool?, openDoors: Int, doorCount: Int, trunkAjar: Bool?) -> Bool {
        locked == true && (doorCount == 0 || openDoors == 0) && trunkAjar != true
    }

    struct Content: Equatable {
        let title: String
        let body: String
    }

    static func content(reasons: [Reason], telemetryAge: TimeInterval) -> Content? {
        guard !reasons.isEmpty else { return nil }
        var parts: [String] = []
        for reason in reasons {
            switch reason {
            case .doorsOpen(let n): parts.append(n == 1 ? "bir kapı açık" : "\(n) kapı açık")
            case .trunkOpen: parts.append("bagaj açık")
            case .unlocked: parts.append("kilit açık")
            }
        }
        let summary = parts.joined(separator: ", ")
        let minutes = Int((telemetryAge / 60).rounded(.down))
        let when = minutes < 1 ? "az önce" : "\(minutes) dk önce"
        let title = reasons.contains(.unlocked) && reasons.count == 1
            ? "Araç kilitsiz kalmış olabilir" : "Araç açık kalmış olabilir"
        let body = "Son bilinen durum (\(when)): \(summary). Kilitlemek için dokun; komut onayınla gönderilir."
        return Content(title: title, body: body.prefix(1).uppercased() + body.dropFirst())
    }
}
