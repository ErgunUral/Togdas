import Foundation

/// ProximityCycleGuard durumunun VIN bazlı kalıcılığı.
///
/// Neden: guard bellekte durur ve oturum yenilenince sıfırlanıyordu;
/// açma guard'ı bu yüzden yeni yaklaşımları reddediyordu.
/// Yalnız guard durumu saklanır; karar `ProximityCycleGuard`'da kalır.
///
/// Kasıtlı sınırlar:
/// - VIN yalnız anahtarda geçer, metinlere/loglara yazılmaz.
/// - Süresi geçmiş holdUntil kaydı temizlenir.
struct ProximityCycleGuardStore {
    let store: KeyValueStore

    static func key(_ vin: String) -> String { "toqdas.proximity.cycleGuard.\(vin)" }

    func load(vin: String) -> ProximityCycleGuard? {
        guard let data = store.data(forKey: Self.key(vin)),
              let guard_ = try? JSONDecoder().decode(ProximityCycleGuard.self, from: data) else {
            return nil
        }
        return guard_
    }

    func save(_ guard_: ProximityCycleGuard, vin: String) {
        guard let data = try? JSONEncoder().encode(guard_) else { return }
        store.set(data, forKey: Self.key(vin))
    }

    func clear(vin: String) {
        store.removeObject(forKey: Self.key(vin))
    }
}
