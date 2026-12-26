import Foundation
import OSLog

/// Uygulama genelindeki teknik logların tek giriş noktası.
///
/// Dinamik içerikler varsayılan olarak private/hash ile yazılır. Böylece
/// VIN, servis hata metni veya BLE protokol ayrıntısı üretim logunda açık
/// biçimde görünmez; yetkili geliştirici Console üzerinden olayın hash'ini
/// ve akışını yine takip edebilir.
enum ToqdasLogger {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.toqdas.ios.dev",
        category: "Toqdas"
    )

    static func debug(_ message: String) {
        logger.debug("\(message, privacy: .private(mask: .hash))")
    }

    static func info(_ message: String) {
        logger.info("\(message, privacy: .private(mask: .hash))")
    }

    static func error(_ message: String) {
        logger.error("\(message, privacy: .private(mask: .hash))")
    }
}
