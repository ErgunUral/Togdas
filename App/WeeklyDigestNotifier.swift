import Foundation
@preconcurrency import UserNotifications

/// Haftalık sürüş özeti bildirimi (opt-in). Her pazar 19:00'da yerel olarak gösterilir.
///
/// İçerik `AssistantWeekly` ile cihazda hesaplanır; yapay zeka anahtarı ya da ağ gerektirmez.
/// Bildirim zamanı geldiğinde uygulama çalışmadığı için metin, zamanlama sırasında
/// (uygulama açıldığında) yazılır. Bu yüzden her ön plana geçişte yeniden zamanlanır.
enum WeeklyDigestNotifier {
    static let identifier = "toqdas.weekly.digest"
    static let enabledKey = "toqdas.weeklyDigest.enabled"

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    /// Ayar açıkken bildirimi (yeniden) zamanlar; kapalıysa bekleyen bildirimi kaldırır.
    static func refresh(vin: String?, now: Date = Date()) {
        let center = UNUserNotificationCenter.current()
        guard isEnabled, let vin, !vin.isEmpty else {
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
            return
        }
        _ = Task { @MainActor in
            let settings = await center.notificationSettings()
            var authorized = settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
            if settings.authorizationStatus == .notDetermined {
                authorized = (try? await center.requestAuthorization(options: [.alert, .sound])) == true
            }
            guard authorized else { return }
            schedule(vin: vin, now: now, center: center)
        }
    }

    private static func schedule(vin: String, now: Date, center: UNUserNotificationCenter) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul") ?? .current
        var components = DateComponents()
        components.weekday = 1        // Pazar
        components.hour = 19
        components.minute = 0

        let body = AssistantWeekly.answer(vin: vin, now: now)
        let content = UNMutableNotificationContent()
        content.title = "Haftalık sürüş özeti"
        content.body = body
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }
}
