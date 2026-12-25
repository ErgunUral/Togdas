import AppIntents
import Foundation

/// Ultra Eylem Düğmesi / Kısayollar / Siri için salt okunur durum (#8).
/// Saatin son bilinen snapshot'ını okur; **komut göndermez**, ağa çıkmaz.
/// Meta veri metinleri sabittir (App Intents işlemcisi literal ister;
/// WidgetKit'teki interpolasyon çökmesinden ders).
struct ToqdasStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "Toqdas durumu"
    static let description = IntentDescription("Araç kilidi, batarya, menzil ve 12 V durumunu söyler. Komut göndermez.")
    static let openAppWhenRun = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let snapshot = UserDefaults.standard.data(forKey: "toqdas.watch.snapshot.v1")
            .flatMap { try? JSONDecoder().decode(WatchSnapshot.self, from: $0) }
        let text = ComplicationPresentation.spokenStatus(snapshot: snapshot, now: Date())
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}

struct ToqdasWatchShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ToqdasStatusIntent(),
            phrases: ["\(.applicationName) durumu", "\(.applicationName) aracım nasıl"],
            shortTitle: "Araç durumu",
            systemImageName: "car.fill")
        AppShortcut(
            intent: LockCarWatchIntent(),
            phrases: ["\(.applicationName) arabamı kilitle"],
            shortTitle: "Kilitle",
            systemImageName: "lock.fill")
        AppShortcut(
            intent: UnlockCarWatchIntent(),
            phrases: ["\(.applicationName) arabamı aç"],
            shortTitle: "Aç",
            systemImageName: "lock.open.fill")
    }
}
