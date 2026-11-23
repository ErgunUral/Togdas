import Testing
import Foundation
@testable import Toqdas

@MainActor
struct ClimateViewModelTests {
    private func makeSUT(vin: String = "TESTVIN0000000001") -> ClimateViewModel {
        let defaults = UserDefaults(suiteName: "ClimateViewModelTests.\(UUID().uuidString)")!
        let prefs = GaragePreferences(store: defaults)
        let model = GarageModel(api: ToggAPI(), ble: BleConnection(), preferences: prefs)
        let vehicle = Vehicle(vin: vin, name: "T10X", plate: "34TST34", model: "T10X", access: .owner)
        return ClimateViewModel(model: model, vehicle: vehicle)
    }

    @Test func defaults() {
        let vm = makeSUT()
        #expect(vm.isOn == false)
        #expect(vm.isKnown == false)
        #expect(vm.statusAt == nil)
        #expect(vm.isBusy == false)
        #expect(vm.note == nil)
        #expect(vm.pending == nil)
        #expect(vm.targetTemperature == 22.0)
    }

    @Test func temperatureTextFormats() {
        let vm = makeSUT()
        vm.targetTemperature = 21.5
        #expect(vm.temperatureText == "21,5°C")
        vm.targetTemperature = 22.0
        #expect(vm.temperatureText == "22,0°C")
    }

    @Test func displayOnUsesPendingWhenPresent() {
        let vm = makeSUT()
        vm.isOn = false
        vm.pending = true
        #expect(vm.displayOn == true)
        vm.pending = false
        #expect(vm.displayOn == false)
    }

    @Test func displayOnFallsBackToIsOn() {
        let vm = makeSUT()
        vm.pending = nil
        vm.isOn = true
        #expect(vm.displayOn == true)
        vm.isOn = false
        #expect(vm.displayOn == false)
    }

    @Test func statusFreshRequiresKnownAndRecent() {
        let vm = makeSUT()
        #expect(vm.statusFresh == false)
        vm.isKnown = true
        #expect(vm.statusFresh == false)
        vm.statusAt = Date()
        #expect(vm.statusFresh == true)
        vm.statusAt = Date().addingTimeInterval(-120)
        #expect(vm.statusFresh == false)
    }
}
