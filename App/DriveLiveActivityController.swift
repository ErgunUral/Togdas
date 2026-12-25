import ActivityKit
import Foundation

/// Bugünkü sürüş etkinliğini başlatır, günceller ve kapatır.
/// APNs olmadığı için güncelleme yalnızca uygulama çalışırken yapılır (şarj etkinliğiyle aynı sınır).
@MainActor
enum DriveLiveActivityController {
    static var isActive: Bool {
        !Activity<DriveActivityAttributes>.activities.isEmpty
    }

    /// Etkinliği açar. Bugün kayıt yoksa ya da izin kapalıysa false döner.
    @discardableResult
    static func start(vehicleName: String, vin: String, now: Date = Date()) -> Bool {
        guard ActivityAuthorizationInfo().areActivitiesEnabled,
              let state = state(vin: vin, now: now) else { return false }
        end()
        do {
            _ = try Activity.request(
                attributes: DriveActivityAttributes(vehicleName: vehicleName),
                content: ActivityContent(state: state, staleDate: now.addingTimeInterval(DriveActivityState.staleAfter)))
            return true
        } catch {
            return false
        }
    }

    /// Açık etkinliği güncel günlük veriyle yeniler.
    static func refresh(vin: String, now: Date = Date()) {
        guard let state = state(vin: vin, now: now) else { return }
        let content = ActivityContent(state: state, staleDate: now.addingTimeInterval(DriveActivityState.staleAfter))
        // Activity nesnesi görevler arası aktarılmaz (Swift 6); görevde yeniden alınır.
        Task {
            for activity in Activity<DriveActivityAttributes>.activities {
                await activity.update(content)
            }
        }
    }

    static func end() {
        Task {
            for activity in Activity<DriveActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    private static func state(vin: String, now: Date) -> DriveActivityState? {
        let key = DriveActivityState.todayKey(now)
        let today = DrivingStatsStore(vin: vin)
            .dailySummaries(days: 1, now: now)
            .last { $0.date == key }
        guard let today else { return nil }
        return DriveActivityState(
            km: today.km,
            startPercent: today.startPercent.map { Int($0.rounded()) },
            percent: today.endPercent.map { Int($0.rounded()) },
            updatedAt: now)
    }
}
