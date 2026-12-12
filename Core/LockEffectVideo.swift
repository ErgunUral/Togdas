// Kullanıcının bir kez ürettiği (ör. yapay zekâyla canlandırılmış fotoğraf)
// kilitleme / açma videoları. Yalnız cihazda saklanır, dışarı gönderilmez.
// Doğrulanan kilit değişikliğinde araç görünümünde bir kez sessiz oynar.

import Foundation

public enum LockEffectVideo {
    public static let maxDuration: Double = 15
    public static let maxBytes: Int64 = 150 * 1_024 * 1_024

    /// Kabul edilmezse kullanıcıya gösterilecek Türkçe neden; uygunsa nil.
    public static func rejection(duration: Double?, bytes: Int64?) -> String? {
        guard let duration, duration.isFinite, duration > 0 else { return "Video süresi okunamadı." }
        if duration > maxDuration {
            return "Video \(Int(duration.rounded())) sn; en çok \(Int(maxDuration)) sn olmalı."
        }
        if let bytes, bytes > maxBytes { return "Video çok büyük (en çok 150 MB)." }
        return nil
    }

    public static func fileName(kind: LockEffect.Kind, vin: String) -> String {
        let safe = vin.filter { $0.isLetter || $0.isNumber }
        return "lock-effect-\(kind == .lock ? "lock" : "unlock")-\(safe.isEmpty ? "default" : safe).mov"
    }

    public static func directory(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("LockEffectVideos", isDirectory: true)
    }

    public static func url(kind: LockEffect.Kind, vin: String, in directory: URL = directory()) -> URL {
        directory.appendingPathComponent(fileName(kind: kind, vin: vin))
    }

    public static func existing(kind: LockEffect.Kind, vin: String, in directory: URL = directory(),
                                fileManager: FileManager = .default) -> URL? {
        let u = url(kind: kind, vin: vin, in: directory)
        return fileManager.fileExists(atPath: u.path) ? u : nil
    }

    /// Geçici dosyayı kalıcı yere taşır (varsa eskisinin yerine).
    @discardableResult
    public static func install(from source: URL, kind: LockEffect.Kind, vin: String,
                               in directory: URL = directory(), fileManager: FileManager = .default) throws -> URL {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let target = url(kind: kind, vin: vin, in: directory)
        if fileManager.fileExists(atPath: target.path) { try fileManager.removeItem(at: target) }
        try fileManager.copyItem(at: source, to: target)
        return target
    }

    public static func remove(vin: String, in directory: URL = directory(), fileManager: FileManager = .default) {
        for kind in [LockEffect.Kind.lock, .unlock] {
            try? fileManager.removeItem(at: url(kind: kind, vin: vin, in: directory))
        }
    }
}
