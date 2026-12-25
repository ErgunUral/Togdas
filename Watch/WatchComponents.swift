import SwiftUI

/// WatchGarageView hero kartı: kilit durumu, araç adı, bağlantı durumu.
/// Ayrı struct olarak çıkarıldı (WatchGarageView monolitini hafifletir).
struct WatchHeroCard: View {
    let vehicleName: String
    let lockText: String
    let lockIcon: String
    let lockColor: Color
    let connectionText: String
    let isStale: Bool
    let telemetryFresh: Bool
    let hasSnapshot: Bool
    let detailLine: String?
    let ready: Bool
    let canRefresh: Bool
    let onRefresh: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var lockAnimation: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.24)
    }

    var body: some View {
        VStack(spacing: WatchTheme.md) {
            HStack(spacing: WatchTheme.xs) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ARAÇ DURUMU")
                        .font(WatchTheme.fontMicro)
                        .foregroundStyle(WatchTheme.muted)
                        .tracking(0.8)
                    Text(vehicleName)
                        .font(WatchTheme.fontSection)
                        .foregroundStyle(WatchTheme.primary)
                        .lineLimit(1)
                }
                Spacer(minLength: WatchTheme.xs)
                statusPill
            }

            HStack(alignment: .center, spacing: WatchTheme.md) {
                ZStack {
                    Circle()
                        .fill(lockColor.opacity(0.12))
                    Circle()
                        .stroke(lockColor.opacity(0.34), lineWidth: 1)
                    Circle()
                        .stroke(lockColor.opacity(0.2), lineWidth: 1)
                        .scaleEffect(lockIcon == "lock.fill" && !isStale && !reduceMotion ? 1.12 : 1)
                        .opacity(lockIcon == "lock.fill" && !isStale && !reduceMotion ? 0.35 : 0)
                        .animation(
                            lockIcon == "lock.fill" && !isStale && !reduceMotion
                                ? .easeInOut(duration: 1.3).repeatForever(autoreverses: true)
                                : lockAnimation,
                            value: lockIcon
                        )
                    Image(systemName: lockIcon)
                        .font(WatchTheme.fontTitle2)
                        .foregroundStyle(lockColor)
                        .id(lockIcon)
                        .rotationEffect(
                            .degrees(lockIcon == "lock.fill" && !isStale && !reduceMotion ? 360 : 0)
                        )
                        .transition(
                            reduceMotion
                                ? .opacity
                                : .scale(scale: 0.82).combined(with: .opacity)
                        )
                        .animation(
                            lockIcon == "lock.fill" && !isStale && !reduceMotion
                                ? .linear(duration: 2.4).repeatForever(autoreverses: false)
                                : lockAnimation,
                            value: lockIcon
                        )
                }
                .frame(width: 72, height: 72)
                .animation(lockAnimation, value: lockIcon)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: WatchTheme.xxs) {
                    Text(lockText)
                        .font(WatchTheme.fontHeadline)
                        .foregroundStyle(lockColor)
                        .lineLimit(2)
                        .animation(lockAnimation, value: lockText)
                    Text(connectionText)
                        .font(WatchTheme.fontDetail)
                        .foregroundStyle(WatchTheme.muted)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                }
            }

            if telemetryFresh, let detailLine {
                Text(detailLine)
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            } else if isStale {
                Text("Veri eski; komut göndermeden önce yenileyin.")
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            } else if !ready, hasSnapshot {
                Text("Komut için taze telemetri ve hazır anahtar gerekir.")
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if hasSnapshot {
                Button(action: onRefresh) {
                    Label("Veriyi yenile", systemImage: "arrow.clockwise")
                        .font(WatchTheme.fontMicro)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(canRefresh ? WatchTheme.warning : WatchTheme.accent)
                .accessibilityLabel("Veriyi yenile")
                .accessibilityHint("iPhone'dan güncel araç verisi ister.")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(WatchTheme.lg)
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [lockColor.opacity(0.16), WatchTheme.surface],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .stroke(lockColor.opacity(0.35), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(vehicleName), \(lockText), \(connectionText)")
    }

    private var statusPill: some View {
        let text: String
        let color: Color
        if ready {
            text = "Hazır"
            color = WatchTheme.positive
        } else if isStale {
            text = "Eski"
            color = WatchTheme.warning
        } else if !hasSnapshot {
            text = "Bekliyor"
            color = WatchTheme.muted
        } else {
            text = "Sınırlı"
            color = WatchTheme.warning
        }
        return Text(text)
            .font(WatchTheme.fontMicro)
            .foregroundStyle(color)
            .padding(.horizontal, WatchTheme.sm)
            .padding(.vertical, WatchTheme.xxs)
            .background(Capsule().fill(color.opacity(0.16)))
            .animation(lockAnimation, value: ready)
            .animation(lockAnimation, value: isStale)
            .accessibilityLabel("Durum: \(text)")
    }
}

/// WatchGarageView metrik ızgarası: 2 sütun × 4 satır kurumsal karo düzeni.
struct WatchMetricGrid: View {
    let batteryText: String
    let batteryIcon: String
    let batteryTint: Color?
    let rangeText: String
    let temperatureText: String
    let trunkText: String
    let trunkTint: Color?
    let auxBatteryText: String
    let auxTint: Color?
    let odometerText: String
    let lastSeenText: String?
    let sessionQualityText: String?

    var body: some View {
        VStack(spacing: WatchTheme.sm) {
            HStack(spacing: WatchTheme.sm) {
                metricTile(title: "Batarya", value: batteryText,
                           systemImage: batteryIcon, tint: batteryTint)
                metricTile(title: "Menzil", value: rangeText, systemImage: "road.lanes")
            }
            HStack(spacing: WatchTheme.sm) {
                metricTile(title: "Dış sıcaklık", value: temperatureText, systemImage: "thermometer.medium")
                metricTile(title: "Bagaj", value: trunkText, systemImage: "car.side", tint: trunkTint)
            }
            HStack(spacing: WatchTheme.sm) {
                metricTile(title: "12V akü", value: auxBatteryText, systemImage: "bolt.batteryblock", tint: auxTint)
                metricTile(title: "Kilometre", value: odometerText, systemImage: "speedometer")
            }
            HStack(spacing: WatchTheme.sm) {
                metricTile(title: "Son görülme", value: lastSeenText ?? "—", systemImage: "eye")
                metricTile(title: "Oturum", value: sessionQualityText ?? "—", systemImage: "antenna.radiowaves.left.and.right")
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func metricTile(title: String, value: String, systemImage: String,
                            tint: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: WatchTheme.xxs) {
            HStack(spacing: WatchTheme.xs) {
                Image(systemName: systemImage)
                    .font(WatchTheme.fontMicro)
                    .foregroundStyle(tint ?? WatchTheme.muted)
                    .accessibilityHidden(true)
                Text(title)
                    .font(WatchTheme.fontLabel)
                    .foregroundStyle(WatchTheme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Text(value)
                .font(WatchTheme.fontValue)
                .foregroundStyle(tint ?? WatchTheme.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, WatchTheme.md)
        .padding(.vertical, WatchTheme.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.row, style: .continuous)
                .fill(WatchTheme.surfaceVariant)
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.row, style: .continuous)
                .stroke((tint ?? WatchTheme.outline).opacity(tint == nil ? 0.55 : 0.72), lineWidth: 0.6)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

struct WatchConnectionRecoveryCard: View {
    let isRecovering: Bool
    let onRefresh: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var isRefreshing = false

    private var recoveryAnimation: Animation? {
        isRecovering && !reduceMotion
            ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true)
            : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: WatchTheme.sm) {
            HStack(spacing: WatchTheme.xs) {
                Image(systemName: isRecovering ? "arrow.triangle.2.circlepath" : "iphone.slash")
                    .scaleEffect(isRecovering && !reduceMotion ? 1.12 : 1)
                    .animation(recoveryAnimation, value: isRecovering)
                    .accessibilityHidden(true)
                Text(isRecovering ? "iPhone bağlantısı yenileniyor" : "Araç verisi bekleniyor")
            }
            .font(WatchTheme.fontSection)
            .foregroundStyle(WatchTheme.warning)

            Text(
                isRecovering
                    ? "iPhone yeniden bağlanıyor. Güncel araç verisi geldiğinde bu ekran otomatik yenilenir."
                    : "iPhone uygulamasını açın ve güncel araç verisini almak için yenileyin."
            )
            .font(WatchTheme.fontDetail)
            .foregroundStyle(WatchTheme.muted)
            .fixedSize(horizontal: false, vertical: true)

            Button {
                guard !isRefreshing else { return }
                isRefreshing = true
                onRefresh()
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 1_200_000_000)
                    guard !Task.isCancelled else { return }
                    isRefreshing = false
                }
            } label: {
                Group {
                    if isRefreshing {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Label("Veriyi yenile", systemImage: "arrow.clockwise")
                            .font(WatchTheme.fontCaptionSemibold)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(WatchTheme.warning)
            .disabled(isRefreshing)
            .accessibilityLabel(isRefreshing ? "Veri yenileniyor" : "Veriyi yenile")
            .accessibilityHint("iPhone'dan güncel araç verisi ister.")
        }
        .padding(WatchTheme.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(isVisible ? 1 : 0)
        .scaleEffect(isVisible || reduceMotion ? 1 : 0.97)
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.22),
            value: isVisible
        )
        .onAppear {
            if reduceMotion {
                isVisible = true
            } else {
                withAnimation(.easeOut(duration: 0.22)) {
                    isVisible = true
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .fill(WatchTheme.warning.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.card, style: .continuous)
                .stroke(WatchTheme.warning.opacity(0.35), lineWidth: 0.75)
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(
            isRecovering ? "iPhone bağlantısı yenileniyor" : "Araç verisi bekleniyor"
        )
    }
}

struct WatchCommandStatusBanner: View {
    let isPending: Bool
    let isSuccessful: Bool
    let message: String
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false

    private var statusAnimation: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.24)
    }

    var body: some View {
        HStack(alignment: .top, spacing: WatchTheme.sm) {
            ZStack {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .opacity(isPending ? 1 : 0)
                    .scaleEffect(isPending ? 1 : 0.82)

                Image(systemName: isSuccessful ? "checkmark.circle" : "exclamationmark.triangle")
                    .opacity(isPending ? 0 : 1)
                    .scaleEffect(isPending ? 0.82 : 1)
            }
            .font(WatchTheme.fontFootnoteBold)
            .foregroundStyle(tint)
            .frame(width: 18, height: 18)
            .animation(statusAnimation, value: isPending)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: WatchTheme.xxs) {
                Text(isPending ? "Komut gönderiliyor" : "Son komut")
                    .font(WatchTheme.fontSection)
                    .foregroundStyle(WatchTheme.primary)

                Text(message)
                    .font(WatchTheme.fontDetail)
                    .foregroundStyle(WatchTheme.muted)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(WatchTheme.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(isVisible ? 1 : 0)
        .scaleEffect(isVisible || reduceMotion ? 1 : 0.97)
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.22),
            value: isVisible
        )
        .onAppear {
            if reduceMotion {
                isVisible = true
            } else {
                withAnimation(.easeOut(duration: 0.22)) {
                    isVisible = true
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: WatchTheme.row, style: .continuous)
                .fill(tint.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: WatchTheme.row, style: .continuous)
                .stroke(tint.opacity(0.35), lineWidth: 0.75)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(isPending ? "Komut gönderiliyor" : "Son komut"): \(message)")
    }
}
