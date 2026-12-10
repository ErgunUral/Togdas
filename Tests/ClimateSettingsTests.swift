import XCTest
@testable import ToqdasCore

/// `ClimateSettings`: klima hedef sıcaklık kalıcılığı.
final class ClimateSettingsTests: XCTestCase {
    private final class MemoryStore: KeyValueStore {
        var values: [String: Any] = [:]
        func string(forKey key: String) -> String? { values[key] as? String }
        func bool(forKey key: String) -> Bool { values[key] as? Bool ?? false }
        func object(forKey key: String) -> Any? { values[key] }
        func integer(forKey key: String) -> Int { values[key] as? Int ?? 0 }
        func data(forKey key: String) -> Data? { values[key] as? Data }
        func set(_ value: Any?, forKey key: String) {
            if let value { values[key] = value } else { values.removeValue(forKey: key) }
        }
        func removeObject(forKey key: String) { values.removeValue(forKey: key) }
    }

    func testKeyFormatMatchesPreviousLiteral() {
        XCTAssertEqual(ClimateSettings.targetKey("V1"), "toqdas.climateTarget.V1")
    }

    func testMissingTargetIsNil() {
        let settings = ClimateSettings(store: MemoryStore())
        XCTAssertNil(settings.target(vin: "V1"))
        XCTAssertFalse(settings.hasTarget(vin: "V1"))
    }

    func testTargetRoundTripAndHasTarget() {
        let settings = ClimateSettings(store: MemoryStore())
        settings.setTarget(21.5, vin: "V1")
        XCTAssertEqual(settings.target(vin: "V1"), 21.5)
        XCTAssertTrue(settings.hasTarget(vin: "V1"))

        // nil yazımı = kaydı kaldırma; "araç durumundan ilk hedef alma"
        // kararı tekrar devreye girer.
        settings.setTarget(nil, vin: "V1")
        XCTAssertNil(settings.target(vin: "V1"))
        XCTAssertFalse(settings.hasTarget(vin: "V1"))
    }

    func testVinsAreIsolated() {
        let settings = ClimateSettings(store: MemoryStore())
        settings.setTarget(20, vin: "V1")
        XCTAssertNil(settings.target(vin: "V2"))
    }

    // MARK: - Son seçilen sıcaklık hafızası

    /// Anahtar biçimi `ClimateViewModel` içindeki eski literalle aynı kalmalı;
    /// değişirse mevcut kullanıcıların hafızası sessizce kaybolur.
    func testLastTargetKeyFormatMatchesPreviousLiteral() {
        let settings = ClimateSettings(store: MemoryStore())
        settings.saveLastTargetTemperature(24, vin: "V1")
        XCTAssertEqual(settings.lastTargetTemperature(vin: "V1"), 24)
        XCTAssertTrue(settings.hasSavedTarget(vin: "V1"))
        // Anahtar sabit literal olarak da doğrulanır.
        XCTAssertEqual(
            (settings.store.object(forKey: "toqdas.climateLastTarget.V1") as? NSNumber)?.doubleValue,
            24
        )
    }

    func testMissingLastTargetIsNil() {
        let settings = ClimateSettings(store: MemoryStore())
        XCTAssertNil(settings.lastTargetTemperature(vin: "V1"))
        XCTAssertFalse(settings.hasSavedTarget(vin: "V1"))
    }

    func testLastTargetRoundTripOverwrites() {
        let settings = ClimateSettings(store: MemoryStore())
        settings.saveLastTargetTemperature(23.5, vin: "V1")
        settings.saveLastTargetTemperature(26, vin: "V1")
        XCTAssertEqual(settings.lastTargetTemperature(vin: "V1"), 26)
        XCTAssertTrue(settings.hasSavedTarget(vin: "V1"))
    }

    /// Hafıza "son tercih", `target` ise "araçtaki ayarlı hedef"tir; birbirine
    /// karışmamalı (araç 22°C'deyken kullanıcı 24°C seçmiş olabilir).
    func testLastTargetIsIndependentFromCurrentTarget() {
        let settings = ClimateSettings(store: MemoryStore())
        settings.setTarget(22, vin: "V1")
        XCTAssertNil(settings.lastTargetTemperature(vin: "V1"))

        settings.saveLastTargetTemperature(24, vin: "V1")
        XCTAssertEqual(settings.target(vin: "V1"), 22)
        XCTAssertEqual(settings.lastTargetTemperature(vin: "V1"), 24)

        settings.setTarget(nil, vin: "V1")
        XCTAssertEqual(settings.lastTargetTemperature(vin: "V1"), 24)
    }

    func testLastTargetVinsAreIsolated() {
        let settings = ClimateSettings(store: MemoryStore())
        settings.saveLastTargetTemperature(24, vin: "V1")
        XCTAssertNil(settings.lastTargetTemperature(vin: "V2"))
        XCTAssertFalse(settings.hasSavedTarget(vin: "V2"))
    }
}
