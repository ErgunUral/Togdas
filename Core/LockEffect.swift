// Kilit / kilit açma görsel efekti — saf zamanlama mantığı.
// Efekt yalnız kilit değişikliği araç durumuyla DOĞRULANINCA oynar (ACK değil).
// Bu bir temsildir: araçtaki gerçek dörtlü, ayna, korna ölçülmez.

import Foundation

public enum LockEffect {
    public enum Kind: Equatable, Sendable, CaseIterable {
        case lock
        case unlock
        case trunkOpen
        case trunkClose

        /// Bagaj efekti mi (aynalara/kilide dokunmaz)?
        public var isTrunk: Bool { self == .trunkOpen || self == .trunkClose }
    }

    /// Bir an için çizim durumu.
    public struct Frame: Equatable, Sendable {
        /// Dörtlüler yanıyor mu?
        public var hazards: Bool
        /// 0 = aynalar açık, 1 = tam katlı.
        public var mirrorFold: Double
        /// Korna dalgasının ilerlemesi (0…1); nil = dalga yok.
        public var hornWave: Double?
        /// Son durum ikonu (kilit / açık kilit) görünsün mü?
        public var showsFinalIcon: Bool
        /// Araç altı aydınlatma yoğunluğu (0…1).
        public var underglow: Double = 0
        /// Ön farlar (beyaz) yoğunluğu (0…1).
        public var headlights: Double = 0
        /// Bagaj kapağı: 0 = kapalı, 1 = tam açık.
        public var trunkOpen: Double = 0
        /// false = bu efekt aynaları hareket ettirmez (bagaj); çizim dinlenme
        /// konumunu kullanır.
        public var affectsMirrors: Bool = true
    }

    /// Bagaj kapağı konumu. Açma: 0.3–1.6 sn arası kalkar; kapama tersi.
    public static func trunkPosition(_ kind: Kind, at t: Double, reduceMotion: Bool = false) -> Double {
        switch kind {
        case .trunkOpen:
            if reduceMotion { return t >= 0 ? 1 : 0 }
            return progress(t, from: 0.3, to: 1.6)
        case .trunkClose:
            if reduceMotion { return t >= 0 ? 0 : 1 }
            return 1 - progress(t, from: 0.3, to: 1.6)
        case .lock, .unlock:
            return 0
        }
    }

    /// Ön farlar. Açma: dörtlüden sonra yanar ve efekt sonuna kadar açık
    /// kalır. Kilitleme: açık başlar, kilit ikonuyla birlikte söner.
    public static func headlights(_ kind: Kind, at t: Double, reduceMotion: Bool = false) -> Double {
        let end = duration(kind, reduceMotion: reduceMotion)
        guard t >= 0, t < end else { return 0 }
        if reduceMotion { return kind == .unlock ? 1 : 0 }
        switch kind {
        case .unlock:
            return min(1, max(0, (t - 0.45) / 0.3))
        case .lock:
            return 1 - min(1, max(0, (t - 1.1) / 0.4))
        case .trunkOpen, .trunkClose:
            return 0
        }
    }

    /// Araç altı aydınlatma. Kilitleme: dörtlülerle birlikte nabız, sonra söner.
    /// Açma: yumuşak yanar, bir süre kalır (karşılama), sonra söner.
    public static func underglow(_ kind: Kind, at t: Double, reduceMotion: Bool = false) -> Double {
        let end = duration(kind, reduceMotion: reduceMotion)
        guard t >= 0, t < end else { return 0 }
        if reduceMotion { return t < 0.8 ? 0.6 : 0 }
        switch kind {
        case .lock:
            let blinking = (t < 0.35) || (t >= 0.7 && t < 1.05)
            if blinking { return 1 }
            if t < 1.05 { return 0.35 }
            return max(0, 0.35 * (1 - (t - 1.05) / 0.9))
        case .unlock:
            if t < 0.4 { return t / 0.4 }
            if t < 1.2 { return 1 }
            return max(0, 1 - (t - 1.2) / 0.4)
        case .trunkOpen, .trunkClose:
            // Mavi: kapak hareketi boyunca yanar, sonra söner.
            if t < 0.3 { return t / 0.3 }
            if t < 1.8 { return 1 }
            return max(0, 1 - (t - 1.8) / 0.5)
        }
    }

    public static let note = "Temsilî gösterim · araçtaki dörtlü, ayna ve korna ölçülmez."
    /// Doğrulanmış kilitlemede kornanın (ses/titreşim) tetiklendiği an.
    public static let hornAt: Double = 0.05

    /// `BleConnection.lastEvent` doğrulama metninden efekt türü.
    /// Sözleşme BleConnection'dadır: "Kapılar kilitli; …araç durumuyla doğrulandı."
    /// / "Kapı kilitleri açık; …araç durumuyla doğrulandı." Doğrulanmamış
    /// (ACK, gönderildi, doğrulanamadı) metinler efekt üretmez.
    public static func kind(forEvent event: String) -> Kind? {
        guard event.contains("araç durumuyla doğrulandı") else { return nil }
        if event.hasPrefix("Kapılar kilitli") { return .lock }
        if event.hasPrefix("Kapı kilitleri açık") { return .unlock }
        return nil
    }

    public static func duration(_ kind: Kind, reduceMotion: Bool = false) -> Double {
        if reduceMotion { return 1.2 }
        switch kind {
        case .lock: return 2.4
        case .unlock: return 1.6
        case .trunkOpen, .trunkClose: return 2.4
        }
    }

    /// Efekt rengi (kullanıcı tercihi 2026-12-12): kilitleme KIRMIZI,
    /// açma YEŞİL. Işıklar, kenar parıltısı ve son ikon bu renkle çizilir.
    public struct Tint: Equatable, Sendable {
        public let red: Double
        public let green: Double
        public let blue: Double
    }

    /// Sinyal / dörtlü rengi (far, stop, ayna sinyali): her zaman turuncu.
    /// Kırmızı/yeşil yalnız araç altı ışık, korna halkası ve son ikondadır.
    public static let signalTint = Tint(red: 1.0, green: 0.62, blue: 0.1)

    public static func tint(_ kind: Kind) -> Tint {
        switch kind {
        case .lock: return Tint(red: 1.0, green: 0.23, blue: 0.19)
        case .unlock: return Tint(red: 0.19, green: 0.82, blue: 0.35)
        case .trunkOpen, .trunkClose: return Tint(red: 0.2, green: 0.6, blue: 1.0)
        }
    }

    /// Kornanın (ses + titreşim) çalınıp çalınmayacağı: yalnız kilitlemede.
    public static func honks(_ kind: Kind) -> Bool { kind == .lock }

    /// Efekt oynamıyorken sabit çizim: kilitliyse aynalar katlı.
    public static func resting(locked: Bool?) -> Frame {
        Frame(hazards: false, mirrorFold: locked == true ? 1 : 0, hornWave: nil, showsFinalIcon: false)
    }

    /// `t` saniyedeki kare. Süre dolunca son (dinlenme) kare döner.
    public static func frame(_ kind: Kind, at t: Double, reduceMotion: Bool = false) -> Frame {
        var f = rawFrame(kind, at: t, reduceMotion: reduceMotion)
        f.underglow = underglow(kind, at: t, reduceMotion: reduceMotion)
        f.headlights = headlights(kind, at: t, reduceMotion: reduceMotion)
        f.trunkOpen = trunkPosition(kind, at: t, reduceMotion: reduceMotion)
        f.affectsMirrors = !kind.isTrunk
        return f
    }

    private static func rawFrame(_ kind: Kind, at t: Double, reduceMotion: Bool) -> Frame {
        let end = duration(kind, reduceMotion: reduceMotion)
        let finalFold: Double = kind == .lock ? 1 : 0
        if kind.isTrunk {
            // Tek yanıp sönme (dikkat), korna yok, ikon kapak durduktan sonra.
            let active = t >= 0 && t < end
            return Frame(hazards: active && !reduceMotion ? t < 0.4 : (active && t < 0.8),
                         mirrorFold: 0, hornWave: nil,
                         showsFinalIcon: t >= (reduceMotion ? 0 : 1.6))
        }
        if t >= end || t < 0 {
            return Frame(hazards: false, mirrorFold: finalFold, hornWave: nil, showsFinalIcon: t >= end)
        }
        if reduceMotion {
            // Yanıp sönme ve hareket yok: dörtlü sabit yanar, ayna anında son konumda.
            return Frame(hazards: t < 0.8, mirrorFold: finalFold, hornWave: nil, showsFinalIcon: true)
        }
        switch kind {
        case .lock:
            // İki yanıp sönme: 0–0.35 ve 0.7–1.05.
            let hazards = (t < 0.35) || (t >= 0.7 && t < 1.05)
            let fold = progress(t, from: 0.2, to: 0.9)
            let wave: Double? = t < 0.6 ? t / 0.6 : nil
            return Frame(hazards: hazards, mirrorFold: fold, hornWave: wave, showsFinalIcon: t >= 1.1)
        case .unlock:
            // Tek yanıp sönme, aynalar açılır, korna yok.
            let hazards = t < 0.4
            let fold = 1 - progress(t, from: 0.2, to: 0.9)
            return Frame(hazards: hazards, mirrorFold: fold, hornWave: nil, showsFinalIcon: t >= 0.9)
        case .trunkOpen, .trunkClose:
            return Frame(hazards: false, mirrorFold: 0, hornWave: nil, showsFinalIcon: false)
        }
    }

    private static func progress(_ t: Double, from a: Double, to b: Double) -> Double {
        min(1, max(0, (t - a) / (b - a)))
    }
}

/// Efekti aracın imzalı kilit durumundaki GERÇEK değişikliğe bağlar; komutun
/// kaynağı (pano, yakınlık, saat, kart anahtar, aracın kendi kilitlemesi)
/// fark etmez. "Zaten kilitliydi" gibi değişmeyen durum efekt üretmez.
public struct LockEffectDecider: Sendable {
    /// Önceki okuma bundan eskiyse (ör. uzun kopukluk sonrası ilk okuma)
    /// değişiklik "şimdi oldu" sayılmaz; sessizce güncellenir.
    public static let continuityWindow: TimeInterval = 120

    public private(set) var lastLocked: Bool?
    public private(set) var lastSeenAt: Date?

    public init() {}

    /// Bagaj durumu (true = açık) için aynı geçiş kuralı.
    public mutating func observeTrunk(open: Bool?, at date: Date) -> LockEffect.Kind? {
        switch observe(locked: open, at: date) {
        case .lock: return .trunkOpen
        case .unlock: return .trunkClose
        default: return nil
        }
    }

    public mutating func observe(locked: Bool?, at date: Date) -> LockEffect.Kind? {
        guard let locked else { return nil }
        // Daha eski bir okuma (sıra dışı) durumu geri almaz.
        if let seen = lastSeenAt, date < seen { return nil }
        defer {
            lastLocked = locked
            lastSeenAt = date
        }
        guard let previous = lastLocked, let seen = lastSeenAt,
              previous != locked,
              date >= seen, date.timeIntervalSince(seen) <= Self.continuityWindow
        else { return nil }
        return locked ? .lock : .unlock
    }
}

/// Görülemeyen anda (uygulama arka planda / başka sekme) olan değişiklik
/// bekletilir; bu süre içinde ekrana dönülürse bir kez oynar.
public enum LockEffectPending {
    public static let maxAge: TimeInterval = 120

    public static func playable(occurredAt: Date, now: Date) -> Bool {
        let age = now.timeIntervalSince(occurredAt)
        return age >= 0 && age <= maxAge
    }

    /// Durum satırına eklenen gecikme notu ("· 1 dk önce"); taze ise nil.
    public static func ageText(occurredAt: Date, now: Date) -> String? {
        let age = now.timeIntervalSince(occurredAt)
        guard age >= 10 else { return nil }
        return age < 60 ? "\(Int(age)) sn önce" : "\(Int(age / 60)) dk önce"
    }
}
