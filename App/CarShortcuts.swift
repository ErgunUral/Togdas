import AppIntents
import UIKit

/// Siri/Shortcuts ile tetiklenen araç komutları. Komutlar uygulama içi BLE
/// hattına URL üzerinden iletilir; READY ve taze telemetri koşulu yine geçerlidir.
@MainActor
private func openShortcut(_ action: ShortcutAction) async {
    guard let url = ShortcutLink.url(for: action) else { return }
    _ = await UIApplication.shared.open(url)
}

struct LockCarIntent: AppIntent {
    static let title: LocalizedStringResource = "Arabamı kilitle"
    static let description = IntentDescription("Toqdas ile aracı kilitler.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        await openShortcut(.lock)
        return .result()
    }
}

struct UnlockCarIntent: AppIntent {
    static let title: LocalizedStringResource = "Arabamı aç"
    static let description = IntentDescription("Toqdas ile aracın kilidini açar.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        await openShortcut(.unlock)
        return .result()
    }
}

struct TrunkOpenIntent: AppIntent {
    static let title: LocalizedStringResource = "Bagajı aç"
    static let description = IntentDescription("Toqdas ile bagajı açar.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        await openShortcut(.trunkOpen)
        return .result()
    }
}

struct TrunkCloseIntent: AppIntent {
    static let title: LocalizedStringResource = "Bagajı kapat"
    static let description = IntentDescription("Toqdas ile bagajı kapatır.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        await openShortcut(.trunkClose)
        return .result()
    }
}

struct ToqdasShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: LockCarIntent(), phrases: ["\(.applicationName) arabamı kilitle"],
                    shortTitle: "Kilitle", systemImageName: "lock.fill")
        AppShortcut(intent: UnlockCarIntent(), phrases: ["\(.applicationName) arabamı aç"],
                    shortTitle: "Aç", systemImageName: "lock.open.fill")
        AppShortcut(intent: TrunkOpenIntent(), phrases: ["\(.applicationName) bagajı aç"],
                    shortTitle: "Bagaj aç", systemImageName: "car.side")
        AppShortcut(intent: TrunkCloseIntent(), phrases: ["\(.applicationName) bagajı kapat"],
                    shortTitle: "Bagaj kapat", systemImageName: "car.side")
        AppShortcut(intent: VehicleStatusIntent(),
                    phrases: ["\(.applicationName) araç durumu",
                              "\(.applicationName) pil durumu"],
                    shortTitle: "Araç durumu", systemImageName: "car.fill")
        AppShortcut(intent: ChargingSpendIntent(),
                    phrases: ["\(.applicationName) bu ay şarj harcamam",
                              "\(.applicationName) şarj bütçem"],
                    shortTitle: "Şarj harcaması", systemImageName: "bolt.car.fill")
        AppShortcut(intent: LastCommandIntent(),
                    phrases: ["\(.applicationName) son komut",
                              "\(.applicationName) son komut sonucu"],
                    shortTitle: "Son komut", systemImageName: "clock.arrow.circlepath")
        AppShortcut(intent: VehicleSecuredIntent(),
                    phrases: ["\(.applicationName) araç güvende mi",
                              "\(.applicationName) arabam kilitli mi"],
                    shortTitle: "Güvende mi", systemImageName: "lock.shield")
        AppShortcut(intent: AuxiliaryBatteryIntent(),
                    phrases: ["\(.applicationName) 12 volt akü",
                              "\(.applicationName) akü durumu"],
                    shortTitle: "12 V akü", systemImageName: "minus.plus.batteryblock")
        AppShortcut(intent: TireStatusIntent(),
                    phrases: ["\(.applicationName) lastik durumu"],
                    shortTitle: "Lastikler", systemImageName: "tirepressure")
    }
}
