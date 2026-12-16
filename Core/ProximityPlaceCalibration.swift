// Konuma göre yakınlık kalibrasyonu (saf mantık). Genel kalibrasyon her yerde geçerlidir;
// ev bölgesinde yapılan ölçüm (varsa ve geçerliyse) yalnızca evdeyken kullanılır, çünkü
// evdeki sinyal koşulları (duvar, otopark) farklı olabilir.

import Foundation

enum ProximityPlaceCalibration {
    static func homeNearKey(_ vin: String) -> String { "toqdas.proximity.near.home.\(vin)" }
    static func homeFarKey(_ vin: String) -> String { "toqdas.proximity.far.home.\(vin)" }

    /// Evdeysen ve ev kalibrasyonu geçerliyse onu, değilse genel kalibrasyonu döndürür.
    static func select(home: ProximityCalibration?, general: ProximityCalibration?,
                       insideHome: Bool?) -> ProximityCalibration? {
        if insideHome == true, let home, home.isValid { return home }
        return general
    }
}
