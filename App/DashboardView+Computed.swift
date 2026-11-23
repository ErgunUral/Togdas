import SwiftUI

extension DashboardView {
    var battery: Int? {
        telemetry?.batteryPercent.flatMap { value in
            value.isFinite && value >= 0 ? Int(value.rounded()) : nil
        }
    }
    var range: Int? {
        telemetry?.rangeKM.flatMap { value in
            value.isFinite && value >= 0 ? Int(value.rounded()) : nil
        }
    }
    var chargeEstimate: ChargingEstimate {
        ChargingEstimate.calculate(
            capacityKWh: chargeCapacityKWh,
            startPercent: chargeStartPercent,
            targetPercent: chargeTargetPercent,
            pricePerKWh: chargePricePerKWh
        )
    }
    var batteryColor: Color {
        guard let battery else { return ToggTheme.muted }
        if battery > 50 { return ToggTheme.green }
        if battery > 20 { return ToggTheme.orange }
        return ToggTheme.red
    }
    var vehicleBadge: String { vehicle.model.isEmpty ? "T10X" : vehicle.model }
    var chargingLabel: String {
        guard let raw = telemetry?.chargingState else { return "—" }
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
        guard let near = proximity.nearSample, let far = proximity.farSample else { return nil }
        return ProximityCalibration(nearSample: near, farSample: far)
    }
    var climateTemperatureText: String { "\(TurkishFormat.decimal(targetTemperature, digits: 1))°C" }
    var displayClimateOn: Bool { climatePending ?? climateOn }
    var climateStatusFresh: Bool {
        guard climateKnown, let measuredAt = climateStatusAt else { return false }
        return Date().timeIntervalSince(measuredAt) < 90
    }
}
