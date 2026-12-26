import AppIntents

// Kontrol Merkezi düğmeleri için uzantı tarafındaki intent tanımları.
// openAppWhenRun nedeniyle gerçek komut, uygulama süreci içindeki `App/CarShortcuts.swift`
// kopyasında çalışır (BLE hattına URL ile iletilir). Bu kopya yalnızca tanımdır.

@available(iOS 18.0, *)
struct LockCarIntent: AppIntent {
    static let title: LocalizedStringResource = "Arabamı kilitle"
    static let description = IntentDescription("Toqdas ile aracı kilitler.")
    static let openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}

@available(iOS 18.0, *)
struct UnlockCarIntent: AppIntent {
    static let title: LocalizedStringResource = "Arabamı aç"
    static let description = IntentDescription("Toqdas ile aracın kilidini açar.")
    static let openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}
