import XCTest
@testable import ToqdasCore

/// `VehicleAppearance`: VehicleInfo kök alanları (model/color/manufacture),
/// paket görsel adı eşlemesi ve VIN başına kalıcılık.
final class VehicleAppearanceTests: XCTestCase {
    private func info(model: String?, color: String?, manufacture: String?) -> Data {
        var root: [String: Any] = ["telemetry": [:]]
        if let model { root["model"] = model }
        if let color { root["color"] = color }
        if let manufacture { root["manufacture"] = manufacture }
        return try! JSONSerialization.data(withJSONObject: root)
    }

    func testParsesRootFieldsWithoutTouchingTelemetry() {
        let parsed = VehicleAppearance.parse(vehicleInfo: info(model: "T10X", color: "OBSIDIAN_RED", manufacture: "Togg"))
        XCTAssertEqual(parsed?.model, "T10X")
        XCTAssertEqual(parsed?.color, "OBSIDIAN_RED")
        XCTAssertEqual(parsed?.manufacture, "Togg")
    }

    func testMissingAndBlankFieldsBecomeNil() {
        let parsed = VehicleAppearance.parse(vehicleInfo: Data(#"{"telemetry":{},"model":"  ","color":null}"#.utf8))
        XCTAssertNil(parsed)
    }

    func testInvalidJSONReturnsNil() {
        XCTAssertNil(VehicleAppearance.parse(vehicleInfo: Data("bozuk".utf8)))
    }

    func testColorMapIsNormalized() {
        XCTAssertEqual(VehicleAppearance(model: "T10X", color: "OBSIDIAN_RED", manufacture: nil).imageName, "obsidian_red")
        XCTAssertEqual(VehicleAppearance(model: "T10X", color: "Obsidian Red", manufacture: nil).imageName, "obsidian_red")
        XCTAssertEqual(VehicleAppearance(model: "T10F", color: "t10f urla", manufacture: nil).imageName, "t10f_urla")
    }

    func testUnknownSuffixDoesNotGuessAColor() {
        XCTAssertNil(VehicleAppearance(model: nil, color: "Obsidian Red Metallic", manufacture: nil).imageName)
        XCTAssertEqual(VehicleAppearance(model: nil, color: "new white", manufacture: nil).imageName, "new_white")
    }

    func testUnknownColorDoesNotPickAStandIn() {
        XCTAssertNil(VehicleAppearance(model: "T10F", color: "bilinmeyen", manufacture: nil).imageName)
        XCTAssertNil(VehicleAppearance(model: "T10X", color: nil, manufacture: nil).imageName)
    }

    func testOfficialPaintNamesAndCodes() {
        XCTAssertEqual(VehicleAppearance(model: "T10X", color: "Gemlik", manufacture: nil).imageName, "blue")
        XCTAssertEqual(VehicleAppearance(model: "T10X", color: "Oltu", manufacture: nil).imageName, "black")
        XCTAssertEqual(VehicleAppearance(model: "T10X", color: "Urla", manufacture: nil).imageName, "new_white")
        XCTAssertEqual(VehicleAppearance(model: "T10X", color: "color4", manufacture: nil).imageName, "black")
        XCTAssertEqual(VehicleAppearance(model: "T10X", color: "mavi", manufacture: nil).imageName, "blue")
    }

    func testObsidianEditionOverridesBaseColor() {
        let appearance = VehicleAppearance(model: "T10X", color: "red", manufacture: nil, edition: "Obsidian")
        XCTAssertEqual(appearance.imageName, "obsidian_red")
        let noAsset = VehicleAppearance(model: "T10X", color: "blue", manufacture: nil, edition: "BLACK EDITION")
        XCTAssertEqual(noAsset.imageName, "blue")
    }

    func testListColorBeatsVehicleInfoColor() {
        let saved = VehicleAppearance(model: "T10X", color: "PAMUKKALE", manufacture: nil, listColor: "PAMUKKALE", infoColor: "BLUE")
        XCTAssertEqual(saved.imageName, "white")
        let info = VehicleAppearance(model: "CSUV", color: "BLUE", manufacture: "TOGG", infoColor: "BLUE")
        let merged = VehicleAppearance.merging(saved: saved, info: info)
        XCTAssertEqual(merged.imageName, "white")
        XCTAssertEqual(merged.infoColor, "BLUE")
    }

    func testListMetadataIsStored() throws {
        let defaults = UserDefaults(suiteName: "VehicleAppearanceListTests")!
        defaults.removePersistentDomain(forName: "VehicleAppearanceListTests")
        let store = VehicleAppearanceStore(defaults: defaults)
        let vin = "ABC12345678901234"
        let vehicle = Vehicle(
            vin: vin, name: "A", plate: "", model: "T10X", access: .owner,
            color: "AYDER", vehicleColor: "BLUE", edition: ""
        )
        store.applyListMetadata(vehicle)
        let loaded = try XCTUnwrap(store.load(vin: vin))
        XCTAssertEqual(loaded.listColor, "AYDER")
        XCTAssertEqual(loaded.imageName, "green")
    }

    func testNoAppearanceNoImage() {
        XCTAssertNil(VehicleAppearance(model: nil, color: nil, manufacture: nil).imageName)
        XCTAssertNil(VehicleAppearance(model: nil, color: "t10f", manufacture: nil).imageName)
    }

    func testCaptionIsReadable() {
        XCTAssertEqual(
            VehicleAppearance(model: "T10F", color: "t10f_blue", manufacture: "Togg").caption,
            "T10F Blue"
        )
        XCTAssertNil(VehicleAppearance(model: nil, color: nil, manufacture: nil).caption)
    }

    func testBodyStyleCodeIsNotShownInCaption() {
        XCTAssertEqual(VehicleAppearance(model: "CSUV", color: "BLUE", manufacture: "TOGG").caption, "Gemlik · Mavi")
        XCTAssertNil(VehicleAppearance(model: "CSUV", color: nil, manufacture: "TOGG").caption)
    }

    func testStoreRoundTrip() {
        let defaults = UserDefaults(suiteName: "VehicleAppearanceTests")!
        defaults.removePersistentDomain(forName: "VehicleAppearanceTests")
        let store = VehicleAppearanceStore(defaults: defaults)
        let appearance = VehicleAppearance(model: "T10X", color: "blue", manufacture: "Togg")
        store.save(appearance, vin: "TESTVIN")
        XCTAssertEqual(store.load(vin: "TESTVIN"), appearance)
        store.clear(vin: "TESTVIN")
        XCTAssertNil(store.load(vin: "TESTVIN"))
    }

    func testManualColorOverride() {
        let d = UserDefaults(suiteName: "VehicleAppearanceOverrideTests")!
        d.removePersistentDomain(forName: "VehicleAppearanceOverrideTests")
        let store = VehicleAppearanceStore(defaults: d)
        XCTAssertNil(store.loadOverride(vin: "V1"), "varsayılan otomatik")
        store.saveOverride("red", vin: "V1")
        XCTAssertEqual(store.loadOverride(vin: "V1"), "red")
        XCTAssertNil(store.loadOverride(vin: "V2"), "araç başına")
        store.saveOverride("bilinmeyen", vin: "V1")
        XCTAssertNil(store.loadOverride(vin: "V1"), "pakette olmayan görsel kaydedilmez")
        store.saveOverride("grey", vin: "V1")
        store.saveOverride(nil, vin: "V1")
        XCTAssertNil(store.loadOverride(vin: "V1"), "otomatiğe dönüş")
    }
}
