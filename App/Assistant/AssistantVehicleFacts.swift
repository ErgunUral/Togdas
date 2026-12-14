// Asistan için araç verisi toplama: mevcut canlı/bulut telemetrisinden VehicleFacts
// üretir. Veri uydurulmaz; okunamayan alan nil kalır.

import Foundation

extension DashboardView {
    @MainActor
    func assistantVehicleFacts() -> VehicleFacts {
        var facts = VehicleFacts()
        let cloud = vm.telemetry
        facts.batteryPercent = cloud?.batteryPercent
        facts.rangeKM = cloud?.rangeKM
        facts.outsideTemperatureC = cloud?.outsideTemperatureC
        facts.odometerKM = cloud?.odometerKM
        facts.auxiliaryBatteryPercent = cloud?.auxiliaryBatteryPercent
        if let cloud, cloud.tirePressureAvailable {
            facts.tires = cloud.tires.map { VehicleTire(position: $0.position.title, pressurePSI: $0.pressurePSI) }
        }
        facts.charging = chargingLabel == "—" ? nil : chargingLabel

        if let state = ble.telemetry {
            facts.isLocked = state.isLocked
            facts.openDoorCount = state.openDoorCount
            facts.trunkOpen = state.trunkAjar == 1
        }
        if climate.isKnown {
            facts.climateOn = climate.isOn
            facts.climateTargetC = climate.targetTemperature
        }
        if let updatedAt = vm.updatedAt {
            facts.dataAgeSeconds = Date().timeIntervalSince(updatedAt)
        }
        return facts
    }

    @MainActor
    func assistantDetailText() -> String {
        VehicleDetailSummary.text(assistantVehicleFacts())
    }
}
