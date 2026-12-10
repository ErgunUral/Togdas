import UIKit

/// Paketlenen renk render'larını (`vehicle-colors/<ad>.webp`) yükler.
/// Klasör Xcode'da referans (blue folder) olarak eklenir; dosyalar paket
/// kökünde `vehicle-colors/` altında korunur.
enum VehicleRenderAsset {
    static func image(named name: String) -> UIImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "webp", subdirectory: "vehicle-colors") else {
            return nil
        }
        return UIImage(contentsOfFile: url.path)
    }
}
