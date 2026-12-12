import CoreGraphics
import XCTest
@testable import ToqdasCore

final class LockEffectMarkersTests: XCTestCase {
    func testToggleAddsRemovesAndCaps() {
        var m = LockEffectMarkers(imageWidth: 100, imageHeight: 50)
        m.toggle(.light, at: .init(x: 0.1, y: 0.5))
        XCTAssertEqual(m.lights.count, 1)
        m.toggle(.light, at: .init(x: 0.12, y: 0.51)) // yakın → siler
        XCTAssertTrue(m.lights.isEmpty)
        for i in 0..<6 { m.toggle(.light, at: .init(x: Double(i) * 0.15, y: 0.2)) }
        XCTAssertEqual(m.lights.count, LockEffectMarkers.maxLights)
        for i in 0..<3 { m.toggle(.mirror, at: .init(x: Double(i) * 0.3, y: 0.8)) }
        XCTAssertEqual(m.mirrors.count, LockEffectMarkers.maxMirrors)
        m.toggle(.mirror, at: .init(x: 1.4, y: -1)) // sınır dolu
        XCTAssertEqual(m.mirrors.count, 2)
    }

    func testViewPointFitAndFill() {
        let image = CGSize(width: 200, height: 100)
        let view = CGSize(width: 200, height: 200)
        // fit: 200x100 ortada, y 50…150
        XCTAssertEqual(LockEffectMarkers.viewPoint(.init(x: 0.5, y: 0), imageSize: image, viewSize: view, fill: false),
                       CGPoint(x: 100, y: 50))
        // fill: ölçek 2 → 400x200, x -100…300; x=0.1 → -60 kırpılır
        XCTAssertNil(LockEffectMarkers.viewPoint(.init(x: 0.1, y: 0.5), imageSize: image, viewSize: view, fill: true))
        XCTAssertEqual(LockEffectMarkers.viewPoint(.init(x: 0.5, y: 0.5), imageSize: image, viewSize: view, fill: true),
                       CGPoint(x: 100, y: 100))
    }

    func testImagePointRoundTripAndOutside() {
        let image = CGSize(width: 200, height: 100)
        let view = CGSize(width: 200, height: 200)
        let p = LockEffectMarkers.imagePoint(CGPoint(x: 50, y: 75), imageSize: image, viewSize: view)
        XCTAssertEqual(p, .init(x: 0.25, y: 0.25))
        XCTAssertNil(LockEffectMarkers.imagePoint(CGPoint(x: 50, y: 10), imageSize: image, viewSize: view))
    }

    func testStoreMatchesImageFingerprint() {
        let d = UserDefaults(suiteName: "LockEffectMarkersTests")!
        d.removePersistentDomain(forName: "LockEffectMarkersTests")
        var m = LockEffectMarkers(imageWidth: 300, imageHeight: 200)
        m.toggle(.light, at: .init(x: 0.2, y: 0.6))
        LockEffectMarkerStore.save(m, vin: "V1", source: .photo, defaults: d)
        XCTAssertNotNil(LockEffectMarkerStore.valid(vin: "V1", source: .photo, imageSize: CGSize(width: 300, height: 200), defaults: d))
        XCTAssertNil(LockEffectMarkerStore.valid(vin: "V1", source: .photo, imageSize: CGSize(width: 640, height: 480), defaults: d),
                     "yeni fotoğrafta eski noktalar kullanılmaz")
        XCTAssertNil(LockEffectMarkerStore.valid(vin: "V1", source: .render, imageSize: CGSize(width: 300, height: 200), defaults: d))
        LockEffectMarkerStore.save(LockEffectMarkers(imageWidth: 300, imageHeight: 200), vin: "V1", source: .photo, defaults: d)
        XCTAssertNil(LockEffectMarkerStore.load(vin: "V1", source: .photo, defaults: d), "boş küme kaydı siler")
    }
}
