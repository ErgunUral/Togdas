import SwiftUI

struct TripOverviewCard: View {
    let currentTrip: VehicleExtras.Trip?
    let lastChargeTrip: VehicleExtras.Trip?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.md) {
            ZStack(alignment: .topLeading) {
                AIAnimatedBackdrop(reduceMotion: reduceMotion)

                VStack(alignment: .leading, spacing: DSSpace.md) {
                    HStack(alignment: .top, spacing: DSSpace.sm) {
                        SectionHeader(
                            title: "Yolculuğum",
                            subtitle: "Gerçek araç verileriyle akıllı sürüş görünümü"
                        )

                        Spacer(minLength: DSSpace.xs)

                        Label("AI", systemImage: "sparkles")
                            .font(ToggTheme.text(.micro, weight: .bold))
                            .foregroundStyle(DSColor.accent)
                            .padding(.horizontal, DSSpace.xs)
                            .padding(.vertical, DSSpace.xxs)
                            .background(DSColor.accent.opacity(0.12), in: Capsule())
                            .accessibilityLabel("Akıllı sürüş görünümü")
                    }

                    if currentTrip == nil && lastChargeTrip == nil {
                        TripOverviewEmptyState()
                    }
                }
            }
            .padding(DSSpace.md)
            .dsCard(.raised)

            TripSummarySection(
                title: "Güncel Sürüş",
                subtitle: "Şu anki yolculuk",
                icon: "steeringwheel",
                tint: DSColor.accent,
                trip: currentTrip
            )
            .padding(DSSpace.md)
            .dsCard(.raised)

            TripSummarySection(
                title: "Son şarjdan itibaren",
                subtitle: "Şarj sonrası toplam",
                icon: "bolt.car.fill",
                tint: DSColor.positive,
                trip: lastChargeTrip
            )
            .padding(DSSpace.md)
            .dsCard(.raised)
        }
        .scaleEffect(hasAppeared ? 1 : 0.985)
        .opacity(hasAppeared ? 1 : 0)
        .animation(
            reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.82),
            value: hasAppeared
        )
        .onAppear {
            hasAppeared = true
        }
        .accessibilityElement(children: .contain)
    }
}

private struct AIAnimatedBackdrop: View {
    let reduceMotion: Bool

    @State private var rotation: Double = 0
    @State private var shimmer = false

    var body: some View {
        ZStack {
            AngularGradient(
                colors: [
                    DSColor.accent.opacity(0.22),
                    DSColor.positive.opacity(0.08),
                    Color.clear,
                    DSColor.accent.opacity(0.16)
                ],
                center: .center
            )
            .blur(radius: 22)
            .rotationEffect(.degrees(rotation))

            LinearGradient(
                colors: [.clear, DSColor.accent.opacity(0.12), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .offset(x: shimmer ? 260 : -260)
            .blur(radius: 10)
        }
        .allowsHitTesting(false)
        .clipShape(RoundedRectangle(cornerRadius: DSRadius.card, style: .continuous))
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 9).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: false)) {
                shimmer = true
            }
        }
    }
}

private struct TripSummarySection: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    let trip: VehicleExtras.Trip?

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            HStack(spacing: DSSpace.xs) {
                Image(systemName: icon)
                    .font(ToggTheme.text(.body, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 28, height: 28)
                    .background(tint.opacity(0.14), in: Circle())
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(ToggTheme.text(.body, weight: .bold))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(DSColor.muted)
                }

                Spacer()
            }

            if let trip {
                TripMetricGrid(trip: trip, tint: tint)
                if let updatedAt = trip.updatedAt {
                    // TOQ-006: sunucu kaydı 30 dk'dan eskiyse "güncel değil" olarak göster.
                    let isStale = Date().timeIntervalSince(updatedAt) > 30 * 60
                    Text(isStale
                         ? "Veri eski: \(updatedAt.formatted(date: .omitted, time: .shortened)) · güncel değil"
                         : "Veri: \(updatedAt.formatted(date: .omitted, time: .shortened))")
                        .font(ToggTheme.text(.micro))
                        .foregroundStyle(isStale ? DSColor.warning : DSColor.muted)
                }
            } else {
                Text("Bu yolculuk için henüz veri yok")
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
                    .padding(.vertical, DSSpace.xxs)
            }
        }
    }
}

private struct TripMetricGrid: View {
    let trip: VehicleExtras.Trip
    let tint: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    var body: some View {
        let metrics: [TripMetric] = [
            TripMetric(
                title: "Mesafe",
                value: trip.distance.map {
                    Measurement(value: $0, unit: UnitLength.kilometers)
                        .formatted(.measurement(width: .abbreviated, usage: .road))
                },
                icon: "point.topleft.down.to.point.bottomright.curvepath"
            ),
            TripMetric(
                title: "Süre",
                value: trip.durationMinutes.map { durationText($0) },
                icon: "timer"
            ),
            TripMetric(
                title: "Ort. hız",
                value: trip.avgSpeed.map {
                    Measurement(value: $0, unit: UnitSpeed.kilometersPerHour)
                        .formatted(.measurement(width: .abbreviated))
                },
                icon: "speedometer"
            ),
            TripMetric(
                title: "Tüketim",
                value: trip.avgConsumption.map {
                    $0.formatted(.number.precision(.fractionLength(1)))
                },
                icon: "leaf.fill"
            )
        ]

        LazyVGrid(
            columns: [
                GridItem(.flexible(), alignment: .leading),
                GridItem(.flexible(), alignment: .leading)
            ],
            spacing: DSSpace.sm
        ) {
            ForEach(Array(metrics.enumerated()), id: \.element.id) { index, metric in
                TripMetricCell(metric: metric, tint: tint)
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared ? 0 : 10)
                    .animation(
                        reduceMotion ? nil : .easeOut(duration: 0.38).delay(Double(index) * 0.07),
                        value: hasAppeared
                    )
            }
        }
        .onAppear {
            guard !hasAppeared else { return }
            if reduceMotion {
                hasAppeared = true
            } else {
                withAnimation(.easeOut(duration: 0.38)) {
                    hasAppeared = true
                }
            }
        }
        .onChange(of: trip.distance) { _, _ in
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                hasAppeared = true
            }
        }
    }

    private func durationText(_ minutes: Int) -> String {
        let hours = minutes / 60
        let remainingMinutes = minutes % 60

        if hours == 0 {
            return "\(remainingMinutes.formatted()) dk"
        }

        if remainingMinutes == 0 {
            return "\(hours.formatted()) sa"
        }

        return "\(hours.formatted()) sa \(remainingMinutes.formatted()) dk"
    }
}

private struct TripMetric: Identifiable {
    let title: String
    let value: String?
    let icon: String

    var id: String { title }
}

private struct TripMetricCell: View {
    let metric: TripMetric
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.xxs) {
            HStack(spacing: DSSpace.xxs) {
                Image(systemName: metric.icon)
                    .font(ToggTheme.text(.micro, weight: .semibold))
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)

                Text(metric.title)
                    .font(ToggTheme.text(.micro))
                    .foregroundStyle(DSColor.muted)
            }

            Text(metric.value ?? "—")
                .font(ToggTheme.text(.body, weight: .bold))
                .foregroundStyle(.white)
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DSSpace.sm)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(metric.title): \(metric.value ?? "veri yok")")
    }
}

private struct TripOverviewEmptyState: View {
    var body: some View {
        Label("Yolculuk verisi bekleniyor", systemImage: "road.lanes")
            .font(ToggTheme.text(.micro))
            .foregroundStyle(DSColor.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
