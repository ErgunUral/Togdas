// Araç fotoğrafı üzerinde kilit efekti noktaları (far/stop ve aynalar).
// Noktalar görselin kendi koordinatında 0…1 normalize saklanır; ekrandaki
// ölçekleme (fill/fit) `viewPoint` ile çevrilir. Görsel değişince (boyut
// parmak izi tutmaz) noktalar yok sayılır — yanlış yerde ışık yanmaz.

import CoreGraphics
import Foundation

public struct LockEffectMarkers: Codable, Equatable, Sendable {
    public struct Point: Codable, Equatable, Sendable {
        public var x: Double
        public var y: Double
        public init(x: Double, y: Double) { self.x = x; self.y = y }
    }

    public static let maxLights = 4
    public static let maxMirrors = 2

    /// Görselin piksel boyutu (parmak izi).
    public var imageWidth: Double
    public var imageHeight: Double
    public var lights: [Point]
    public var mirrors: [Point]

    public init(imageWidth: Double, imageHeight: Double, lights: [Point] = [], mirrors: [Point] = []) {
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.lights = lights
        self.mirrors = mirrors
    }

    public var isEmpty: Bool { lights.isEmpty && mirrors.isEmpty }

    public func matches(imageSize: CGSize) -> Bool {
        abs(imageWidth - Double(imageSize.width)) < 1 && abs(imageHeight - Double(imageSize.height)) < 1
    }

    public enum Kind: Sendable { case light, mirror }

    /// Dokunma: yakında (≤ 0.06) aynı türden nokta varsa siler, yoksa ekler
    /// (sınır doluysa ekleme yapılmaz).
    public mutating func toggle(_ kind: Kind, at p: Point) {
        func near(_ a: Point) -> Bool { hypot(a.x - p.x, a.y - p.y) <= 0.06 }
        switch kind {
        case .light:
            if let i = lights.firstIndex(where: near) { lights.remove(at: i) }
            else if lights.count < Self.maxLights { lights.append(clamped(p)) }
        case .mirror:
            if let i = mirrors.firstIndex(where: near) { mirrors.remove(at: i) }
            else if mirrors.count < Self.maxMirrors { mirrors.append(clamped(p)) }
        }
    }

    private func clamped(_ p: Point) -> Point {
        Point(x: min(1, max(0, p.x)), y: min(1, max(0, p.y)))
    }

    /// Normalize görsel noktasını görünüm noktasına çevirir. `fill` =
    /// scaledToFill (kırpılır), değilse scaledToFit (boşluk kalır). Kırpılan
    /// alana düşen nokta için nil döner.
    public static func viewPoint(_ p: Point, imageSize: CGSize, viewSize: CGSize, fill: Bool) -> CGPoint? {
        guard imageSize.width > 0, imageSize.height > 0, viewSize.width > 0, viewSize.height > 0 else { return nil }
        let sx = viewSize.width / imageSize.width
        let sy = viewSize.height / imageSize.height
        let scale = fill ? max(sx, sy) : min(sx, sy)
        let drawn = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let origin = CGPoint(x: (viewSize.width - drawn.width) / 2, y: (viewSize.height - drawn.height) / 2)
        let point = CGPoint(x: origin.x + CGFloat(p.x) * drawn.width, y: origin.y + CGFloat(p.y) * drawn.height)
        guard point.x >= -0.5, point.y >= -0.5,
              point.x <= viewSize.width + 0.5, point.y <= viewSize.height + 0.5 else { return nil }
        return point
    }

    /// Görünüm noktasını (fit çizim) normalize görsel noktasına çevirir;
    /// görsel dışına düşerse nil.
    public static func imagePoint(_ v: CGPoint, imageSize: CGSize, viewSize: CGSize) -> Point? {
        guard imageSize.width > 0, imageSize.height > 0, viewSize.width > 0, viewSize.height > 0 else { return nil }
        let scale = min(viewSize.width / imageSize.width, viewSize.height / imageSize.height)
        let drawn = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let origin = CGPoint(x: (viewSize.width - drawn.width) / 2, y: (viewSize.height - drawn.height) / 2)
        let x = Double((v.x - origin.x) / drawn.width)
        let y = Double((v.y - origin.y) / drawn.height)
        guard (0...1).contains(x), (0...1).contains(y) else { return nil }
        return Point(x: x, y: y)
    }
}

/// VIN + görsel kaynağı (fotoğraf / sistem görseli) başına kalıcılık.
public enum LockEffectMarkerStore {
    public enum Source: String, Sendable { case photo, render }

    public static func key(vin: String, source: Source) -> String {
        "toqdas.lockEffect.markers.\(source.rawValue).\(vin)"
    }

    public static func load(vin: String, source: Source, defaults: UserDefaults = .standard) -> LockEffectMarkers? {
        guard let data = defaults.data(forKey: key(vin: vin, source: source)) else { return nil }
        return try? JSONDecoder().decode(LockEffectMarkers.self, from: data)
    }

    /// Boş işaret kümesi kaydı siler.
    public static func save(_ markers: LockEffectMarkers, vin: String, source: Source, defaults: UserDefaults = .standard) {
        let k = key(vin: vin, source: source)
        if markers.isEmpty { defaults.removeObject(forKey: k); return }
        if let data = try? JSONEncoder().encode(markers) { defaults.set(data, forKey: k) }
    }

    /// Bu görsel için geçerli işaretler (boyut tutmazsa nil).
    public static func valid(vin: String, source: Source, imageSize: CGSize, defaults: UserDefaults = .standard) -> LockEffectMarkers? {
        guard let m = load(vin: vin, source: source, defaults: defaults), m.matches(imageSize: imageSize), !m.isEmpty else { return nil }
        return m
    }
}
