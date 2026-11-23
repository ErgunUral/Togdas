import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// VIN başına yerel araç fotoğrafı saklar.
/// Fotoğraf verisi ve VIN PII olarak loglanmaz.
struct VehiclePhotoStore {
    private let fileManager: FileManager
    private let baseDirectory: URL

    init(fileManager: FileManager = .default, baseDirectory: URL? = nil) {
        self.fileManager = fileManager
        if let baseDirectory {
            self.baseDirectory = baseDirectory
        } else {
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.baseDirectory = appSupport.appendingPathComponent("vehicle-photos", isDirectory: true)
        }
    }

    func photoURL(for vin: String) -> URL? {
        guard let name = fileName(for: vin) else { return nil }
        return baseDirectory.appendingPathComponent(name)
    }

    func loadPhotoData(for vin: String) -> Data? {
        guard let url = photoURL(for: vin),
              fileManager.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else { return nil }
        return data
    }

    @discardableResult
    func savePhotoData(_ data: Data, for vin: String) throws -> URL {
        guard let url = photoURL(for: vin) else { throw VehiclePhotoStoreError.invalidVIN }
        guard !data.isEmpty else { throw VehiclePhotoStoreError.encodingFailed }
        try fileManager.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
        return url
    }

    @discardableResult
    func removePhoto(for vin: String) throws -> Bool {
        guard let url = photoURL(for: vin) else { throw VehiclePhotoStoreError.invalidVIN }
        guard fileManager.fileExists(atPath: url.path) else { return false }
        try fileManager.removeItem(at: url)
        return true
    }

    func hasPhoto(for vin: String) -> Bool {
        guard let url = photoURL(for: vin) else { return false }
        return fileManager.fileExists(atPath: url.path)
    }

    private func fileName(for vin: String) -> String? {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let sanitized = String(vin.uppercased().unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" })
            .trimmingCharacters(in: CharacterSet(charactersIn: "_"))
        guard !sanitized.isEmpty else { return nil }
        return "\(sanitized).jpg"
    }

#if canImport(UIKit)
    func loadPhoto(for vin: String) -> UIImage? {
        guard let data = loadPhotoData(for: vin) else { return nil }
        return UIImage(data: data)
    }

    @discardableResult
    func savePhoto(_ image: UIImage, for vin: String, maxDimension: CGFloat = 1600, compressionQuality: CGFloat = 0.82) throws -> URL {
        let prepared = Self.scaled(image, maxDimension: maxDimension)
        guard let data = prepared.jpegData(compressionQuality: compressionQuality) else {
            throw VehiclePhotoStoreError.encodingFailed
        }
        return try savePhotoData(data, for: vin)
    }

    private static func scaled(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        #if os(watchOS)
        return image
        #else
        let size = image.size
        guard size.width > 0, size.height > 0 else { return image }
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return image }
        let scale = maxDimension / maxSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
        #endif
    }
#endif
}

enum VehiclePhotoStoreError: Error, LocalizedError {
    case invalidVIN
    case encodingFailed

    var errorDescription: String? {
        switch self {
        case .invalidVIN: return "Araç fotoğrafı kaydedilemedi."
        case .encodingFailed: return "Fotoğraf işlenemedi."
        }
    }
}
