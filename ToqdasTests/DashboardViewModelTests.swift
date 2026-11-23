import Testing
import Foundation
@testable import Toqdas

@MainActor
struct DashboardViewModelTests {
    private func makeSUT(vin: String = "TESTVIN0000000001") -> (DashboardViewModel, GarageModel) {
        let defaults = UserDefaults(suiteName: "DashboardViewModelTests.\(UUID().uuidString)")!
        let prefs = GaragePreferences(store: defaults)
        let model = GarageModel(api: ToggAPI(), ble: BleConnection(), preferences: prefs)
        let vehicle = Vehicle(vin: vin, name: "T10X", plate: "34TST34", model: "T10X", access: .owner)
        let vm = DashboardViewModel(model: model, vehicle: vehicle)
        return (vm, model)
    }

    @Test func defaults() {
        let (vm, _) = makeSUT()
        #expect(vm.tab == .vehicle)
        #expect(vm.telemetry == nil)
        #expect(vm.updatedAt == nil)
        #expect(vm.isBusy == false)
        #expect(vm.errorText == nil)
        #expect(vm.facingError == nil)
        #expect(vm.geofenceNotice == nil)
        #expect(vm.stateSnapshot == nil)
        #expect(vm.hasAuthenticatedBLE == false)
        #expect(vm.readyNoticeRequested == false)
        #expect(vm.pendingAutomaticCommandKind == nil)
        #expect(vm.chargeStartPercent == 20.0)
        #expect(vm.chargeTargetPercent == 80.0)
        #expect(vm.chargeStartInitialized == false)
    }

    @Test func vehicleIsStored() {
        let (vm, _) = makeSUT(vin: "VINVINVINVINVIN01")
        #expect(vm.vehicle.vin == "VINVINVINVINVIN01")
    }

    @Test func tabCanChange() {
        let (vm, _) = makeSUT()
        vm.tab = .energy
        #expect(vm.tab == .energy)
        vm.tab = .care
        #expect(vm.tab == .care)
        vm.tab = .account
        #expect(vm.tab == .account)
    }

    @Test func errorStateCanBeSet() {
        let (vm, _) = makeSUT()
        vm.errorText = "hata"
        #expect(vm.errorText == "hata")
        vm.facingError = .make(kind: .network, message: "hata")
        #expect(vm.facingError != nil)
    }

    @Test func chargeDefaultsAreReasonable() {
        let (vm, _) = makeSUT()
        #expect(vm.chargeStartPercent >= 0 && vm.chargeStartPercent <= 100)
        #expect(vm.chargeTargetPercent >= 0 && vm.chargeTargetPercent <= 100)
        #expect(vm.chargeTargetPercent > vm.chargeStartPercent)
    }
}
