import ActivityKit
import SwiftUI
import WidgetKit

/// Şarj canlı etkinliği (#10): kilit ekranı + Dynamic Island. Salt okunur;
/// komut yok. Uygulama dışından güncellenemez (APNs yok) — bu yüzden son
/// güncelleme saati hep yazılır ve iOS 15 dk sonra kartı eski gösterir.
struct ChargingLiveActivity: Widget {
    private static let accent = Color(red: 0x31 / 255, green: 0xE6 / 255, blue: 0xD0 / 255)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ChargingActivityAttributes.self) { context in
            lockScreen(context.state, name: context.attributes.vehicleName, stale: context.isStale)
                .activityBackgroundTint(Color.black.opacity(0.85))
                .activitySystemActionForegroundColor(Self.accent)
        } dynamicIsland: { context in
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("%\(s.percent)", systemImage: "bolt.fill")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Self.accent)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(s.target.map { "Hedef %\($0)" } ?? "Hedef yok")
                        .font(.subheadline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(value: s.fraction).tint(Self.accent)
                        Text("\(s.finishText()) · güncelleme \(ChargingActivityState.clock(s.updatedAt))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let added = s.added {
                            Text([added, s.power].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: "bolt.fill").foregroundStyle(Self.accent)
            } compactTrailing: {
                Text("%\(s.percent)").font(.caption.weight(.semibold))
            } minimal: {
                Text("\(s.percent)").font(.caption2.weight(.semibold)).foregroundStyle(Self.accent)
            }
        }
    }

    private func lockScreen(_ s: ChargingActivityState, name: String, stale: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("\(name) şarjda", systemImage: "bolt.car.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Self.accent)
                Spacer()
                Text("%\(s.percent)").font(.title2.weight(.bold)).foregroundStyle(.white)
            }
            ProgressView(value: s.fraction).tint(Self.accent)
            HStack {
                Text(s.target.map { "Hedef %\($0) · \(s.finishText())" } ?? s.finishText())
                Spacer()
                Text(stale ? "Eski · \(ChargingActivityState.clock(s.updatedAt))"
                           : "Güncelleme \(ChargingActivityState.clock(s.updatedAt))")
                    .foregroundStyle(stale ? .orange : .secondary)
            }
            .font(.caption)
            .foregroundStyle(.white)
            if let added = s.added {
                HStack {
                    Text("Bu şarj: \(added)")
                    Spacer()
                    if let power = s.power { Text(power) }
                }
                .font(.caption2).foregroundStyle(.secondary)
            }
            if let remaining = s.remaining {
                Text(remaining).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .accessibilityElement(children: .combine)
    }
}
