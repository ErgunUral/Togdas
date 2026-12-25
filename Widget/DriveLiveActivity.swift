import ActivityKit
import SwiftUI
import WidgetKit

/// Bugünkü sürüş canlı etkinliği: kilit ekranı + Dynamic Island. Salt okunur; komut yok.
struct DriveLiveActivity: Widget {
    private static let accent = Color(red: 0x31 / 255, green: 0xE6 / 255, blue: 0xD0 / 255)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DriveActivityAttributes.self) { context in
            lockScreen(context.state, name: context.attributes.vehicleName, stale: context.isStale)
                .activityBackgroundTint(Color.black.opacity(0.85))
                .activitySystemActionForegroundColor(Self.accent)
        } dynamicIsland: { context in
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(s.kmText, systemImage: "car.fill")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Self.accent)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(s.percent.map { "%\($0)" } ?? "—")
                        .font(.title3.weight(.semibold))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(detailText(s))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                Image(systemName: "car.fill").foregroundStyle(Self.accent)
            } compactTrailing: {
                Text(s.kmText).font(.caption.weight(.semibold))
            } minimal: {
                Image(systemName: "car.fill").foregroundStyle(Self.accent)
            }
        }
    }

    private func detailText(_ s: DriveActivityState) -> String {
        var parts: [String] = []
        if let used = s.usedPoints { parts.append("−\(used) puan") }
        parts.append("güncelleme \(DriveActivityState.clock(s.updatedAt))")
        return parts.joined(separator: " · ")
    }

    private func lockScreen(_ s: DriveActivityState, name: String, stale: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("\(name) · bugün", systemImage: "car.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Self.accent)
                Spacer()
                Text(s.percent.map { "%\($0)" } ?? "—")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
            }
            HStack(alignment: .firstTextBaseline) {
                Text(s.kmText).font(.title3.weight(.semibold)).foregroundStyle(.white)
                Spacer()
                Text(stale ? "eski · \(DriveActivityState.clock(s.updatedAt))" : detailText(s))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
    }
}
