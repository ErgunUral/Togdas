import ActivityKit
import Foundation

/// Bugünkü sürüş canlı etkinliği. iPhone uygulaması ve widget uzantısı ortak kullanır.
/// VIN içermez; yalnız gösterim adı.
struct DriveActivityAttributes: ActivityAttributes {
    typealias ContentState = DriveActivityState
    let vehicleName: String
}
