import AppIntents
import Combine
import Foundation

/// Saatte Siri / Kısayollar ile tetiklenen kilitleme ve kilit açma niyetleri.
///
/// Kasıtlı sınırlar:
/// - Niyetler araç komutunu doğrudan göndermez; yalnız uygulamayı açar ve
///   mevcut onay akışına (`WatchGarageView`) komut adı bırakır. Böylece
///   READY, taze imzalı telemetri ve VIN kapıları aynen uygulanır.
/// - Siri diyaloğu "kilitlendi/açıldı" iddia etmez; isteğin onaya
///   hazırlandığını ve sonucun telemetriden doğrulandığını söyler.
/// - Snapshot yoksa veya VIN boşsa niyet onay açmaz, dürüst ret diyaloğu döner.
@MainActor
final class WatchSiriCommandInbox: ObservableObject {
    static let shared = WatchSiriCommandInbox()

    /// Uygulama açılırken tüketilmeyi bekleyen komut (`lock` / `unlock`).
    @Published private(set) var pendingAction: String?

    private init() {}

    func enqueue(_ action: String) {
        guard action == "lock" || action == "unlock" else { return }
        pendingAction = action
    }

    func consume() {
        pendingAction = nil
    }
}

/// Saat snapshot'ında kullanılabilir bir araç (VIN) var mı?
private func watchSnapshotHasVehicle() -> Bool {
    guard let data = UserDefaults.standard.data(forKey: "toqdas.watch.snapshot.v1"),
          let snapshot = try? JSONDecoder().decode(WatchSnapshot.self, from: data) else {
        return false
    }
    return !snapshot.vin.isEmpty
}

@MainActor
private func prepareSiriCommand(_ action: String) -> IntentDialog {
    guard watchSnapshotHasVehicle() else {
        return IntentDialog(stringLiteral: "Araç verisi hazır değil. iPhone uygulamasını açıp tekrar deneyin.")
    }
    WatchSiriCommandInbox.shared.enqueue(action)
    return action == "lock"
        ? IntentDialog(stringLiteral: "Kilitleme isteği hazır. Saatte onaylayın; sonuç araç telemetrisinden doğrulanır.")
        : IntentDialog(stringLiteral: "Kilit açma isteği hazır. Saatte onaylayın; sonuç araç telemetrisinden doğrulanır.")
}

struct LockCarWatchIntent: AppIntent {
    static let title: LocalizedStringResource = "Arabamı kilitle"
    static let description = IntentDescription("Saatte Toqdas'ı açar ve kilitleme isteğini onaya hazırlar.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        .result(dialog: prepareSiriCommand("lock"))
    }
}

struct UnlockCarWatchIntent: AppIntent {
    static let title: LocalizedStringResource = "Arabamı aç"
    static let description = IntentDescription("Saatte Toqdas'ı açar ve kilit açma isteğini onaya hazırlar.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        .result(dialog: prepareSiriCommand("unlock"))
    }
}

struct ToqdasSiriHelpWatchIntent: AppIntent {
    static let title: LocalizedStringResource = "Toqdas'tan yardım al"
    static let description = IntentDescription("Toqdas Watch komutlarını Siri ile nasıl kullanacağını açıklar.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        .result(dialog: IntentDialog(
            stringLiteral: "Siri'ye “Arabamı kilitle”, “Arabamı aç” veya “Toqdas'a sor” diyebilirsin. Araç komutları Watch'ta onaylanır; sonuç telemetriyle doğrulanır."
        ))
    }
}
