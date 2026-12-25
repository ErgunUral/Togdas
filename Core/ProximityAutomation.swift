import Foundation

enum ProximityAutoOffPolicy {
    static let allowedMinutes = 1...1440

    static func deadline(startedAt: Date, durationMinutes: Int) -> Date? {
        guard allowedMinutes.contains(durationMinutes) else { return nil }
        return startedAt.addingTimeInterval(Double(durationMinutes) * 60)
    }

    static func isExpired(_ deadline: Date, now: Date) -> Bool {
        now >= deadline
    }
}

/// Otomatik açmanın ardından aracın kendi kendine kilitlemesine karşı
/// **tek** doğrulama denemesi. Saha kanıtı (2026-11-19): araç, kapı
/// açılmazsa ~30 sn sonra kendini kilitliyor; telefon hâlâ yakınken yapılan
/// tekrar açma kullanıcıyı kapıda bırakmıyor.
enum AutoUnlockReverifyPolicy {
    /// Araç kendi kilidini ~30 sn'de tamamlıyor; tekrar deneme ondan sonra.
    static let delay: TimeInterval = 32
    /// Açmadan sonra bu süre içinde uzaklaşma algılansa bile otomatik
    /// kilitleme yapılmaz (araç zaten kendi kilitler).
    static let lockGrace: TimeInterval = 90
    static let maxAttempts = 1

    static func shouldReverify(
        elapsed: TimeInterval,
        isLocked: Bool?,
        isNear: Bool,
        attempts: Int
    ) -> Bool {
        guard attempts < maxAttempts else { return false }
        guard elapsed >= delay else { return false }
        return isLocked == true && isNear
    }

    /// Otomatik açmadan hemen sonraki uzaklaşma, kullanıcı henüz kapıya
    /// varmadan kilitleme üretmesin.
    static func allowsAutoLock(elapsedSinceAutoUnlock: TimeInterval?) -> Bool {
        guard let elapsedSinceAutoUnlock else { return true }
        return elapsedSinceAutoUnlock >= lockGrace
    }

    /// Grace dolana kadar beklenecek süre; uzaklaşma grace içinde olduysa
    /// kilitleme bu süre sonunda yeniden değerlendirilir (atlanmaz).
    static func remainingGrace(elapsedSinceAutoUnlock: TimeInterval?) -> TimeInterval {
        guard let elapsedSinceAutoUnlock else { return 0 }
        return max(0, lockGrace - elapsedSinceAutoUnlock)
    }
}

enum ProximityProfile: String, CaseIterable, Identifiable, Hashable {
    case balanced, fast, aggressive, predictive, kalman

    var id: String { rawValue }

    var title: String {
        switch self {
        case .balanced: return "Dengeli"
        case .fast: return "Hızlı"
        case .aggressive: return "Agresif"
        case .predictive: return "Öngörülü"
        case .kalman: return "Kalman"
        }
    }

    var explanation: String {
        switch self {
        case .balanced: return "İki kararlı ölçüm; önerilen başlangıç profili."
        case .fast: return "Tek ölçümle tepki; sinyal dalgalanmasında yanlış tetiklenebilir."
        case .aggressive: return "Tek ölçüm ve dar eşik; en hızlı, yanlış tetikleme olasılığı daha yüksek."
        case .predictive: return "Sinyal yönünü hesaba katar; uzaklaşma/yaklaşmayı biraz erken algılayabilir."
        case .kalman: return "RSSI gürültüsünü filtreler; tepki daha yumuşak olabilir."
        }
    }

    var requiredSamples: Int {
        switch self {
        case .fast, .aggressive: return 1
        case .balanced, .predictive, .kalman: return 2
        }
    }

    /// Uzaklaşma (kilitleme) kararı için gereken ardışık örnek sayısı.
    /// Kapı önünde RSSI ±10 dBm zıplarken tek örnek "uzaklaşma" üretti ve
    /// otomasyon dakikalar içinde 5 kez kilitleme akışı başlattı (cihaz
    /// kanıtı 2026-11-16). Yaklaşma hızlı kalsın; uzaklaşma kararında dört
    /// ardışık örnek + `departureDwell` süresi titremeyi süzer.
    var departureRequiredSamples: Int { 4 }

    /// Uzaklaşma örneklerinin kesintisiz sürmesi gereken süre. Saha kaydı
    /// (2026-11-19): -76 dBm yaklaşma, 5 sn sonra -84 dBm uzaklaşma sayılıp
    /// açma boşa gitti; araç 30 sn sonra kendi kilitledi.
    var departureDwell: TimeInterval {
        switch self {
        case .fast, .aggressive: return 6
        case .balanced, .predictive, .kalman: return 8
        }
    }

    /// Eşik marjı. Kalibrasyon örnekleri arasındaki bandı mümkün olduğunca
    /// korur: ±3 marj 16 dB'lik ölçümü 6 dB'lik ölü banda indiriyordu.
    /// Geniş bant, RSSI gürültüsünde yaklaşma/uzaklaşma flap'ini engeller.
    var thresholdMargin: Int {
        switch self {
        case .balanced, .predictive, .kalman: return 7
        case .fast: return 4
        case .aggressive: return 2
        }
    }

    /// Faster polling uses more BLE reads and therefore more battery.
    var pollInterval: TimeInterval {
        switch self {
        case .fast, .aggressive: return 1
        case .balanced, .predictive, .kalman: return 2
        }
    }
}

enum ProximityRSSIPolicy {
    /// Rejects delayed/out-of-order samples using the selected GATT polling cadence.
    static func isFresh(sampledAt: Date, now: Date, profile: ProximityProfile) -> Bool {
        let age = now.timeIntervalSince(sampledAt)
        return age >= 0 && age <= max(2.0, profile.pollInterval * 2.0)
    }
}

/// RSSI ölçümlerinden araç başı ve araçtan ayrılma eşikleri türetir.
struct ProximityCalibration: Equatable {
    let nearSample: Int
    let farSample: Int

    static let minimumSeparation = 14
    var isValid: Bool {
        nearSample > farSample && nearSample - farSample >= Self.minimumSeparation
    }

    var nearThreshold: Int? {
        thresholdMargin(ProximityProfile.balanced.thresholdMargin, near: true)
    }

    var farThreshold: Int? {
        thresholdMargin(ProximityProfile.balanced.thresholdMargin, near: false)
    }

    func nearThreshold(margin: Int) -> Int? {
        thresholdMargin(margin, near: true)
    }

    func farThreshold(margin: Int) -> Int? {
        thresholdMargin(margin, near: false)
    }

    private func thresholdMargin(_ margin: Int, near: Bool) -> Int? {
        guard isValid else { return nil }
        let midpoint = Double(nearSample + farSample) / 2
        return near
            ? Int(floor(midpoint + Double(margin)))
            : Int(ceil(midpoint - Double(margin)))
    }
}

/// Yakınlık geçişi doğrulandı ama imzalı kilit durumu henüz taze değil.
///
/// Neden gerekli: araç telemetriyi ~60 sn'de bir gönderiyor; yaklaşma anında
/// telemetri 15 sn'den eskiyse yaklaşma eskiden *tüketiliyor* ve kullanıcı
/// uzaklaşıp dönmeden açma hiç denenmiyordu. Artık yaklaşma `window` boyunca
/// bekletilir; taze imzalı durum gelince ve telefon hâlâ yakınsa tek karar
/// verilir. Taze kilit durumu şartı gevşetilmez.
struct PendingApproach: Equatable {
    enum Decision: Equatable {
        case wait
        case cancel(reason: String)
        case proceed(isLocked: Bool)
    }

    /// `LockVerificationPolicy.window` ile hizalı: ölçülen telemetri aralığı
    /// medyanı ~60 sn.
    static let window: TimeInterval = 90
    static let telemetryFreshness: TimeInterval = 15

    let startedAt: Date

    func elapsed(now: Date) -> TimeInterval { now.timeIntervalSince(startedAt) }

    func decide(now: Date, isNear: Bool, telemetryAge: TimeInterval?, isLocked: Bool?) -> Decision {
        guard isNear else {
            return .cancel(reason: "Telefon artık yakın değil; bekleyen açma iptal edildi.")
        }
        if let age = telemetryAge, age >= 0, age < Self.telemetryFreshness, let isLocked {
            return .proceed(isLocked: isLocked)
        }
        if elapsed(now: now) >= Self.window {
            return .cancel(reason: "90 sn içinde taze kilit durumu gelmedi; açma gönderilmedi.")
        }
        return .wait
    }
}

/// İki ardışık RSSI örneğiyle yakın/uzak geçişini filtreler.
struct ProximityGate: Equatable {
    enum Presence: Equatable { case unknown, near, far }
    enum Transition: Equatable { case approached, departed }

    let calibration: ProximityCalibration
    let profile: ProximityProfile
    private(set) var presence: Presence = .unknown
    private var nearCount = 0
    private var farCount = 0
    private var farSince: Date?
    private var previousRSSI: Int?
    private var kalmanEstimate: Double?
    private var kalmanVariance = 8.0
    private var requiresFarBeforeApproach = false
    private var departureOnBaseline = false

    var isAwaitingFarBaseline: Bool { requiresFarBeforeApproach }

    var nearThreshold: Int? { calibration.nearThreshold(margin: profile.thresholdMargin) }
    var farThreshold: Int? { calibration.farThreshold(margin: profile.thresholdMargin) }

    /// Ham örnek yakın eşiğinde mi? (yalnız tanı için)
    func isNearSample(_ rssi: Int) -> Bool {
        guard let nearThreshold else { return false }
        return rssi >= nearThreshold
    }

    /// Ham örnek uzak eşiğinde mi?
    func isFarSample(_ rssi: Int) -> Bool {
        guard let farThreshold else { return false }
        return rssi <= farThreshold
    }

    /// Bağlantı telefon uzak eşiğindeyken koptuysa bu bir uzaklaşma
    /// kanıtıdır: uzak taban şartı karşılanmış sayılır, durum `.far` olur.
    /// Ayrılma (kilitleme) geçişi üretmez.
    mutating func acceptFarBaselineFromLinkLoss() {
        presence = .far
        nearCount = 0
        farCount = 0
        farSince = nil
        requiresFarBeforeApproach = false
    }

    init(calibration: ProximityCalibration, profile: ProximityProfile = .balanced) {
        self.calibration = calibration
        self.profile = profile
    }

    mutating func update(rssi: Int, now: Date = Date()) -> Transition? {
        guard calibration.isValid,
              let nearThreshold = calibration.nearThreshold(margin: profile.thresholdMargin),
              let farThreshold = calibration.farThreshold(margin: profile.thresholdMargin) else { return nil }

        let sample = filteredRSSI(rssi)

        if sample >= nearThreshold {
            farCount = 0
            farSince = nil
            guard !requiresFarBeforeApproach else {
                nearCount = 0
                return nil
            }
            nearCount += 1
            guard nearCount >= profile.requiredSamples, presence != .near else { return nil }
            presence = .near
            return .approached
        }

        if sample <= farThreshold {
            farCount += 1
            nearCount = 0
            if farSince == nil { farSince = now }
            guard farCount >= profile.departureRequiredSamples,
                  let farSince,
                  now.timeIntervalSince(farSince) >= profile.departureDwell else { return nil }
            guard presence != .far else { return nil }
            let previous = presence
            presence = .far
            if requiresFarBeforeApproach {
                requiresFarBeforeApproach = false
                // Uzun kopma sonrası ilk uzak taban: kilitleme isteniyorsa
                // bu uzaklaşma ayrılma olarak bildirilir (açma değil).
                let lockOnBaseline = departureOnBaseline
                departureOnBaseline = false
                return lockOnBaseline ? .departed : nil
            }
            // Uygulama etkinleştirildiğinde ilk ölçüm uzaksa durum belirlenir,
            // ancak ayrılma eylemi yalnızca yakında görüldükten sonra tetiklenir.
            return previous == .near ? .departed : nil
        }

        nearCount = 0
        farCount = 0
        farSince = nil
        return nil
    }

    private mutating func filteredRSSI(_ value: Int) -> Int {
        defer { previousRSSI = value }
        switch profile {
        case .balanced, .fast, .aggressive:
            return value
        case .predictive:
            guard let previousRSSI else { return value }
            let delta = max(-6, min(6, value - previousRSSI))
            return value + Int((Double(delta) * 0.5).rounded())
        case .kalman:
            guard let estimate = kalmanEstimate else {
                kalmanEstimate = Double(value)
                return value
            }
            kalmanVariance += 2.0
            let gain = kalmanVariance / (kalmanVariance + 8.0)
            let updated = estimate + gain * (Double(value) - estimate)
            kalmanVariance *= (1 - gain)
            kalmanEstimate = updated
            return Int(updated.rounded())
        }
    }

    mutating func reset() {
        presence = .unknown
        nearCount = 0
        farCount = 0
        farSince = nil
        previousRSSI = nil
        kalmanEstimate = nil
        kalmanVariance = 8.0
        requiresFarBeforeApproach = false
    }

    /// New authenticated BLE session must establish a fresh far baseline before
    /// an approach can trigger automatic unlocking.
    mutating func requireFreshCycle(departureOnBaseline: Bool = false) {
        reset()
        requiresFarBeforeApproach = true
        self.departureOnBaseline = departureOnBaseline
    }
}
