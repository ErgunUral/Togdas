import ActivityKit
import Foundation

/// Şarj canlı etkinliği (#10) ActivityKit tanımı. iPhone uygulaması ve
/// widget uzantısı ortak kullanır. VIN içermez; yalnız gösterim adı.
struct ChargingActivityAttributes: ActivityAttributes {
    typealias ContentState = ChargingActivityState
    let vehicleName: String
}
