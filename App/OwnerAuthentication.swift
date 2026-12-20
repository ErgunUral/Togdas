import Foundation
import LocalAuthentication

/// Araç kilidi açma gibi hassas komutlar için sahip doğrulaması (Face ID /
/// Touch ID / cihaz parolası).
///
/// Neden tek yer: aynı LAContext kurulumu üç yerde kopyalanmıştı ve
/// biri (URL şeması yolu) hiç doğrulama yapmıyordu. Bütün kilit açma
/// yolları buradan geçer. Doğrulama yapılamıyorsa (ör. parola yok,
/// uygulama arka planda) sonuç `false`dur: komut gönderilmez (fail-closed).
enum OwnerAuthentication {
    @MainActor
    static func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Vazgeç"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else { return false }
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        } catch {
            return false
        }
    }
}
