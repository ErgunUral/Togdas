import XCTest
@testable import ToqdasCore

final class ProximityCycleGuardStoreTests: XCTestCase {
    private func makeStore() -> (ProximityCycleGuardStore, UserDefaults) {
        let suiteName = "ProximityCycleGuardStoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        return (ProximityCycleGuardStore(store: defaults), defaults)
    }

    private func cleanup(_ defaults: UserDefaults) {
        defaults.removePersistentDomain(forName: defaults.description)
    }

    func testSaveLoadRoundTrip() {
        let (store, defaults) = makeStore()
        defer { defaults.removePersistentDomain(forName: defaults.description) }
        let vin = "TESTVIN1234567890"
        var guard_ = ProximityCycleGuard()
        guard_.noteDepartureConfirmed(now: Date())
        store.save(guard_, vin: vin)
        let loaded = store.load(vin: vin)
        XCTAssertNotNil(loaded)
        XCTAssertEqual(loaded?.farSeenInCycle, true)
    }

    func testLoadMissingReturnsNil() {
        let (store, defaults) = makeStore()
        defer { defaults.removePersistentDomain(forName: defaults.description) }
        XCTAssertNil(store.load(vin: "NONEXISTENT"))
    }

    func testClearRemoves() {
        let (store, defaults) = makeStore()
        defer { defaults.removePersistentDomain(forName: defaults.description) }
        let vin = "TESTVIN1234567890"
        var guard_ = ProximityCycleGuard()
        guard_.noteDepartureConfirmed(now: Date())
        store.save(guard_, vin: vin)
        store.clear(vin: vin)
        XCTAssertNil(store.load(vin: vin))
    }

    func testVINSanitizationIsolation() {
        let (store, defaults) = makeStore()
        defer { defaults.removePersistentDomain(forName: defaults.description) }
        let vinA = "VINA"
        let vinB = "VINB"
        var guardA = ProximityCycleGuard()
        guardA.noteDepartureConfirmed(now: Date())
        store.save(guardA, vin: vinA)
        XCTAssertNotNil(store.load(vin: vinA))
        XCTAssertNil(store.load(vin: vinB))
    }
}
