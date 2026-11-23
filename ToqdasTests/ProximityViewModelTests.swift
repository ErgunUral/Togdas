import Testing
import Foundation
@testable import Toqdas

@MainActor
struct ProximityViewModelTests {
    private func makeSUT(vin: String = "TESTVIN0000000001") -> (ProximityViewModel, GarageModel) {
        let defaults = UserDefaults(suiteName: "ProximityViewModelTests.\(UUID().uuidString)")!
        let prefs = GaragePreferences(store: defaults)
        let model = GarageModel(api: ToggAPI(), ble: BleConnection(), preferences: prefs)
        let vehicle = Vehicle(vin: vin, name: "T10X", plate: "34TST34", model: "T10X", access: .owner)
        let vm = ProximityViewModel(ble: model.ble, vehicle: vehicle, model: model)
        return (vm, model)
    }

    @Test func defaults() {
        let (vm, _) = makeSUT()
        #expect(vm.enabled == false)
        #expect(vm.nearSample == nil)
        #expect(vm.farSample == nil)
        #expect(vm.rssiSamples.isEmpty)
        #expect(vm.showConfirmation == false)
        #expect(vm.autoOffEnabled == false)
        #expect(vm.deferredLockTicket == nil)
        #expect(vm.commandCooldownUntil == nil)
    }

    @Test func calibrationNilWhenMissingSamples() {
        let (vm, _) = makeSUT()
        #expect(vm.calibration == nil)
        vm.nearSample = -50
        #expect(vm.calibration == nil)
        vm.nearSample = nil
        vm.farSample = -80
        #expect(vm.calibration == nil)
    }

    @Test func calibrationPresentWhenBothSamplesSet() {
        let (vm, _) = makeSUT()
        vm.nearSample = -50
        vm.farSample = -80
        #expect(vm.calibration != nil)
    }

    @Test func commandsReadyFalseWhenNotReady() {
        let (vm, _) = makeSUT()
        #expect(vm.commandsReady == false)
    }

    @Test func vehicleAndModelStored() {
        let (vm, model) = makeSUT(vin: "VINVINVINVINVIN02")
        #expect(vm.vehicle.vin == "VINVINVINVINVIN02")
        #expect(vm.model === model)
    }
}
