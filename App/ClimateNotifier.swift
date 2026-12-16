import Foundation
@preconcurrency import UserNotifications

/// Doğrulanmış klima açılışı bildirimi.
///
/// Karar `ClimateViewModel`dedir: bildirim yalnız araç durumu **doğrulandıktan**
/// sonra ve aktivasyon başına bir kez gönderilir. Sunucunun `COMPLETED`
/// yanıtı tek başına yeterli değildir; araç "açık" bildirmedikçe
/// "kesin açıldı" denmez.
enum ClimateNotifier {
    static let identifier = "toqdas.climate.on"

    static func notifyOn(vehicleName: String, temperature: Double?) {
        _ = Task { @MainActor in
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            var authorized = settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
                || settings.authorizationStatus == .ephemeral
            if settings.authorizationStatus == .notDetermined {
                authorized = (try? await center.requestAuthorization(options: [.alert, .sound])) == true
            }
            guard authorized else { return }
            post(vehicleName: vehicleName, temperature: temperature)
        }
    }

    private static func post(vehicleName: String, temperature: Double?) {
        // Araçta çalışan sıcaklık yazılır (Trumore vb. başka yerden ayarlanmış
        // olabilir); uygulamadaki seçili hedef değil. Bildirilmediyse uydurulmaz.
        let temp = temperature.map { "araçta \(TurkishFormat.decimal($0, digits: 1))°C" } ?? "sıcaklık bildirilmedi"
        let body = vehicleName.isEmpty
            ? "\(temp.prefix(1).uppercased() + temp.dropFirst()) · araç durumu doğrulandı."
            : "\(vehicleName) · \(temp) · araç durumu doğrulandı."
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: identifier,
                title: "Klima açıldı",
                body: body,
                timeSensitive: true
            ),
            using: SystemNotificationPoster()
        )
    }
}

#if os(iOS)
/// Uygulama ön plandayken de bildirim banner'ı gösterilsin diye temsilci.
/// Arka planda zaten sistem gösterir; bu yalnız "ön planda bastırılma"
/// durumunu kaldırır.
final class AppNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = AppNotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }

    /// "Açık kaldı" bildirimindeki Kilitle düğmesi komut GÖNDERMEZ: uygulamayı
    /// açar ve mevcut onay kapısını ("Kilitle?" → Gönder/Vazgeç) gösterir.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let action = response.actionIdentifier
        if action == LeftOpenPolicy.lockActionIdentifier {
            Task { @MainActor in
                GarageModel.shared.ble.recordDiagnostic("left_open_lock_tapped · bildirimden Kilitle; onay bekleniyor")
                GarageModel.shared.pendingShortcutCommand = .lock
            }
        }
        completionHandler()
    }

    static func registerCategories() {
        let lock = UNNotificationAction(identifier: LeftOpenPolicy.lockActionIdentifier,
                                        title: "Kilitle", options: [.foreground, .authenticationRequired])
        let category = UNNotificationCategory(identifier: LeftOpenPolicy.categoryIdentifier,
                                              actions: [lock], intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }
}
#endif
