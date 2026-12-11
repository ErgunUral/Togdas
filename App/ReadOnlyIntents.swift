import AppIntents
import Foundation

/// Salt okunur Siri/Shortcuts niyetleri.
///
/// Bu niyetler araç komutu göndermez, BLE bağlantısı kurmaz ve kilit/açma
/// akışını tetiklemez. Yalnız uygulamanın en son yayımladığı widget özetini ve
/// bu ayın önbelleğe alınmış gerçek şarj harcamasını okur; veri yoksa tahmin
/// üretmez. Yazma niyetleri `CarShortcuts.swift` içindedir.
struct VehicleStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "Araç durumu"
    static let description = IntentDescription(
        "Pil, menzil ve kilit durumunu salt okunur gösterir; hiçbir komut göndermez."
    )
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let snapshot = VehicleWidgetSnapshotStore.load() else {
            return .result(dialog: "Araç verisi yok. Toqdas'ı açıp bir kez yenileyin.")
        }

        let age = Date().timeIntervalSince(snapshot.savedAt)
        let freshness: String
        if age < 120 {
            freshness = "Az önce güncellendi."
        } else if age < 3_600 {
            freshness = "\(Int(age / 60)) dakika önce güncellendi."
        } else {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "tr_TR")
            formatter.dateFormat = "d MMM HH:mm"
            freshness = "Son güncelleme \(formatter.string(from: snapshot.savedAt)); güncel olmayabilir."
        }

        return .result(
            dialog: "\(snapshot.vehicleName): pil \(snapshot.displayBattery), menzil \(snapshot.displayRange), kilit \(snapshot.displayLock). \(freshness) Bu bilgi yalnız okuma içindir."
        )
    }
}

struct ChargingSpendIntent: AppIntent {
    static let title: LocalizedStringResource = "Bu ay şarj harcamam"
    static let description = IntentDescription(
        "Bu ayın gerçek şarj harcamasını ve varsa bütçe durumunu salt okunur söyler."
    )
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let vin = GaragePreferences().selectedVin else {
            return .result(dialog: "Önce Toqdas'ta bir araç seçin.")
        }
        let store = ChargingSpendStore(vin: vin)
        guard let snapshot = store.snapshot() else {
            return .result(
                dialog: "Bu ay için kayıtlı şarj harcaması yok. Seyahatname'de bu ayın şarjlarını açtığınızda güncellenir."
            )
        }

        let budget = store.budget()
        let limitText: String
        if budget.limitTRY > 0 {
            limitText = " Aylık bütçe \(ChargingBudget.money(budget.limitTRY)); \(budget.percentText) kullanıldı, \(ChargingBudget.money(budget.remainingTRY)) kaldı."
        } else {
            limitText = " Aylık bütçe belirlenmedi."
        }

        return .result(
            dialog: "Bu ay \(ChargingBudget.money(snapshot.amountTRY)) şarj harcaması var.\(limitText) Bu bilgi yalnız okuma içindir."
        )
    }
}

struct LastCommandIntent: AppIntent {
    static let title: LocalizedStringResource = "Son araç komutu"
    static let description = IntentDescription(
        "Son gönderilen araç komutunun sonucunu ve doğrulama durumunu salt okunur gösterir."
    )
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let status = VehicleCommandStatusStore.load()
        guard let status, !status.isStale else {
            return .result(dialog: "Son komut bulunamadı veya 24 saatten eski. Toqdas'ı açıp bir komut gönderin.")
        }

        let noteText = status.note.map { " · \($0)" } ?? ""
        return .result(
            dialog: "\(status.actionLabel) · \(status.verificationText)\(noteText) · \(TurkishFormat.date(status.sentAt, format: "HH:mm")). Bu bilgi yalnız okuma içindir."
        )
    }
}

// MARK: - Kısayollar otomasyonları (#12)

/// "Araç güvende mi?" — otomasyonlar için evet/hayır döner. Taze BLE
/// verisi (kapılar dahil) varsa onu, yoksa diskteki son bilinen kilit/
/// bagaj durumunu (≤24 sa) kullanır. Bilinmiyorsa değer `false` (temkinli),
/// cümle "bilinmiyor" der. Komut göndermez.
struct VehicleSecuredIntent: AppIntent {
    static let title: LocalizedStringResource = "Araç güvende mi"
    static let description = IntentDescription(
        "Kilit, kapı ve bagaj durumunu salt okunur denetler; evet/hayır döner. Komut göndermez."
    )
    static let openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Bool> & ProvidesDialog {
        let model = GarageModel.shared
        let now = Date()
        let answer: VehicleSecurityAnswer
        if let t = model.ble.telemetry, now.timeIntervalSince(t.receivedAt) < 120 {
            answer = VehicleSecurityAnswer.make(
                locked: t.isLocked,
                openDoors: t.doors.isEmpty ? nil : t.doors.filter { $0 != 0 }.count,
                trunkOpen: t.trunkAjar != 0,
                age: now.timeIntervalSince(t.receivedAt))
        } else if let vin = model.selectedVin, let s = VehicleStateSnapshotStore.load(vin: vin) {
            answer = VehicleSecurityAnswer.make(
                locked: s.isLocked, openDoors: nil,
                trunkOpen: s.trunkAjar.map { $0 != 0 },
                age: now.timeIntervalSince(s.observedAt))
        } else {
            answer = VehicleSecurityAnswer.make(locked: nil, openDoors: nil, trunkOpen: nil, age: nil)
        }
        return .result(value: answer.automationValue, dialog: IntentDialog(stringLiteral: answer.text))
    }
}

/// 12 V akü yüzdesi + eğilim tahmini (salt okunur).
struct AuxiliaryBatteryIntent: AppIntent {
    static let title: LocalizedStringResource = "12 V akü durumu"
    static let description = IntentDescription(
        "12 V akü yüzdesini ve son günlerin eğilimini söyler. Komut göndermez."
    )
    static let openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let vin = GarageModel.shared.selectedVin,
              let percent = CloudSnapshotStore().snapshot(for: vin)?.auxiliaryBatteryPercent else {
            return .result(dialog: "12 V akü bilgisi yok. Toqdas'ı açıp bir kez yenileyin.")
        }
        let history = AuxiliaryBatteryHistoryStore(store: UserDefaults.standard)
            .load(key: StorageKeys.auxiliaryHistory(vin))
        let trend = AuxiliaryBatteryTrend.make(history: history, today: Date())
        var text = "12 V akü yüzde \(Int(percent.rounded()))."
        if let summary = trend.summaryText() { text += " Son 7 gün: \(summary)." }
        if let forecast = trend.forecastText() { text += " \(forecast)." }
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}

/// En düşük lastik ve yavaş kaçak şüphesi (salt okunur).
struct TireStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "Lastik durumu"
    static let description = IntentDescription(
        "En düşük lastik basıncını ve yavaş kaçak şüphesini söyler. Komut göndermez."
    )
    static let openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let vin = GarageModel.shared.selectedVin else {
            return .result(dialog: "Araç seçili değil.")
        }
        let history = TirePressureHistoryStore().load(vin: vin)
        let today = TirePressureHistory.dayKey(Date(), calendar: .current)
        let latest = history.positions.compactMap { pos in
            history.samples.last(where: { $0.position == pos && $0.day == today })
        }
        guard let lowest = latest.min(by: { $0.psi < $1.psi }) else {
            return .result(dialog: "Bugün lastik ölçümü yok. Toqdas'ı açıp bir kez yenileyin.")
        }
        let title = TirePosition(rawValue: lowest.position)?.title ?? "Bir lastik"
        var text = "En düşük: \(title) \(Int(lowest.psi.rounded())) psi."
        let leaks = TireLeakDetector.findings(history: history, today: Date())
        if leaks.isEmpty {
            text += " Yavaş kaçak belirtisi yok."
        } else {
            let names = leaks.map { TirePosition(rawValue: $0.position)?.title ?? $0.position }
            text += " Basınç düşüşü: \(names.joined(separator: ", ")). Kontrol ettirmen önerilir."
        }
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}
