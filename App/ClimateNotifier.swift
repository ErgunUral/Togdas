import Foundation
import UserNotifications

/// Doğrulanmış klima açılışı bildirimi.
///
/// Karar `ClimateViewModel`dedir: bildirim yalnız araç durumu **doğrulandıktan**
/// sonra ve aktivasyon başına bir kez gönderilir. Sunucunun `COMPLETED`
/// yanıtı tek başına yeterli değildir; araç "açık" bildirmedikçe
/// "kesin açıldı" denmez.
enum ClimateNotifier {
    static let identifier = "toqdas.climate.on"

    static func notifyOn(vehicleName: String, temperature: Double) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral:
                post(vehicleName: vehicleName, temperature: temperature)
            case .notDetermined:
                center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                    guard granted else { return }
                    post(vehicleName: vehicleName, temperature: temperature)
                }
            default:
                return
            }
        }
    }

    private static func post(vehicleName: String, temperature: Double) {
        let temp = TurkishFormat.decimal(temperature, digits: 1)
        let body = vehicleName.isEmpty
            ? "Hedef \(temp)°C · araç durumu doğrulandı."
            : "\(vehicleName) · hedef \(temp)°C · araç durumu doğrulandı."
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
}
#endif
