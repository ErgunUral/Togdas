import Foundation

enum TelemetrySource: String, Equatable, Sendable {
    case none
    case cloud
    case ble
}

struct TelemetryFreshness: Equatable, Sendable {
    let source: TelemetrySource
    let receivedAt: Date?
    let age: TimeInterval?
    let isStale: Bool

    static func resolve(
        bleReceivedAt: Date? = nil,
        cloudUpdatedAt: Date? = nil,
        now: Date = Date(),
        staleAfter: TimeInterval = 120
    ) -> TelemetryFreshness {
        let candidates: [(TelemetrySource, Date)] = [
            bleReceivedAt.map { (.ble, $0) },
            cloudUpdatedAt.map { (.cloud, $0) }
        ].compactMap { $0 }

        guard let latest = candidates.max(by: { $0.1 < $1.1 }) else {
            return TelemetryFreshness(source: .none, receivedAt: nil, age: nil, isStale: true)
        }

        let age = max(0, now.timeIntervalSince(latest.1))
        return TelemetryFreshness(
            source: latest.0,
            receivedAt: latest.1,
            age: age,
            isStale: age >= staleAfter
        )
    }
}
