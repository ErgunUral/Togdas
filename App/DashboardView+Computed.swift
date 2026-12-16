import SwiftUI

extension DashboardView {
    var battery: Int? {
        vm.telemetry?.batteryPercent.flatMap { value in
            value.isFinite && value >= 0 ? Int(value.rounded()) : nil
        }
    }
    var range: Int? {
        vm.telemetry?.rangeKM.flatMap { value in
            value.isFinite && value >= 0 ? Int(value.rounded()) : nil
        }
    }
    /// Aracın kalan internet kotası (yüzde). Yoksa "—".
    var dataRemainingText: String {
        vm.telemetry?.dataRemainingPercent.flatMap { value in
            value.isFinite && value >= 0 ? "%\(Int(value.rounded()))" : nil
        } ?? "—"
    }
    var chargeEstimate: ChargingEstimate {
        ChargingEstimate.calculate(
            capacityKWh: chargeCapacityKWh,
            startPercent: vm.chargeStartPercent,
            targetPercent: vm.chargeTargetPercent,
            pricePerKWh: chargePricePerKWh
        )
    }
    var batteryColor: Color {
        guard let battery else { return DSColor.muted }
        if battery > 50 { return DSColor.positive }
        if battery > 20 { return DSColor.warning }
        return DSColor.negative
    }
    var vehicleBadge: String { vehicle.model.isEmpty ? "T10X" : vehicle.model }
    var chargingLabel: String {
        guard let raw = vm.telemetry?.chargingState else { return "—" }
        let lower = raw.lowercased()
        if lower.contains("not") { return "Şarj etmiyor" }
        if lower.contains("finish") || lower.contains("complete") { return "Tamamlandı" }
        if lower.contains("charg") { return "Şarj ediyor" }
        if lower.contains("schedule") { return "Planlı" }
        return raw
    }

    var climateTargetKey: String { StorageKeys.climateTarget(vehicle.vin) }
    var proximityEnabledKey: String { StorageKeys.proximityEnabled(vehicle.vin) }
    var proximityNearKey: String { StorageKeys.proximityNear(vehicle.vin) }
    var proximityFarKey: String { StorageKeys.proximityFar(vehicle.vin) }
    var proximityProfileKey: String { StorageKeys.proximityProfile(vehicle.vin) }
    var proximityAutoOffEnabledKey: String { StorageKeys.proximityAutoOffEnabled(vehicle.vin) }
    var proximityAutoOffMinutesKey: String { StorageKeys.proximityAutoOffMinutes(vehicle.vin) }
    var proximityAutoOffCustomKey: String { StorageKeys.proximityAutoOffCustom(vehicle.vin) }
    var proximityAutoOffDeadlineKey: String { StorageKeys.proximityAutoOffDeadline(vehicle.vin) }
    var proximityCalibration: ProximityCalibration? {
        var general: ProximityCalibration?
        if let near = proximity.nearSample, let far = proximity.farSample {
            general = ProximityCalibration(nearSample: near, farSample: far)
        }
        var home: ProximityCalibration?
        if let near = proximity.homeNearSample, let far = proximity.homeFarSample {
            home = ProximityCalibration(nearSample: near, farSample: far)
        }
        return ProximityPlaceCalibration.select(home: home, general: general,
                                                insideHome: model.geofence.isInsideHome)
    }
}

extension DashboardView {
    /// Araç ayrıntıları: son şarj ve mevcut yolculuk, batarya sağlığı, lastik
    /// sıcaklıkları ve araç kimliği. Veri gelmeden kart gösterilmez.
    @ViewBuilder
    var vehicleDetailsCard: some View {
        if let extras = vm.extras {
            VStack(alignment: .leading, spacing: DSSpace.md) {
                SectionHeader(title: "Araç ayrıntıları")
                if let trip = extras.lastChargeTrip {
                    tripBlock("Son şarj yolculuğu", trip: trip)
                }
                if let trip = extras.currentTrip {
                    tripBlock("Mevcut yolculuk", trip: trip)
                }
                detailSection("Batarya") {
                    detailRow("Toplam enerji", extras.batteryTotalEnergy.map { String(format: "%.1f kWh", $0) })
                }
                detailSection("Araç") {
                    detailRow("Model", extras.model)
                    detailRow("Yazılım", extras.softwareVersion)
                }
            }
            .padding(DSSpace.md)
            .dsCard()
        }
    }

    private func tripBlock(_ title: String, trip: VehicleExtras.Trip) -> some View {
        detailSection(title) {
            detailRow("Mesafe", trip.distance.map { String(format: "%.1f km", $0) })
            detailRow("Ortalama hız", trip.avgSpeed.map { String(format: "%.0f km/sa", $0) })
            detailRow("Ortalama tüketim", trip.avgConsumption.map { String(format: "%.1f", $0) })
            detailRow("Süre", trip.durationMinutes.map { "\($0 / 60) sa \($0 % 60) dk" })
        }
    }

    private func detailSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: DSSpace.xs) {
            Text(title)
                .font(ToggTheme.text(.micro, weight: .bold))
                .foregroundStyle(.secondary)
            content()
        }
    }

    private func detailRow(_ label: String, _ value: String?) -> some View {
        HStack {
            Text(label)
                .font(ToggTheme.text(.micro))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value ?? "—")
                .font(ToggTheme.text(.micro, weight: .bold))
                .foregroundStyle(.white)
        }
    }
}
