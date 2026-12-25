import AppIntents
import SwiftUI
import WidgetKit

/// Kontrol Merkezi düğmeleri: kilit ve açma. Komutlar uygulama içi BLE hattına
/// `LockCarIntent` / `UnlockCarIntent` üzerinden iletilir (openAppWhenRun).
/// Klima bu sürümde yok.
@available(iOS 18.0, *)
struct CarLockControl: ControlWidget {
    static let kind = "com.toqdas.control.lock"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: LockCarIntent()) {
                Label("Kilitle", systemImage: "lock.fill")
            }
        }
        .displayName("Arabamı kilitle")
        .description("Toqdas ile aracı kilitler.")
    }
}

@available(iOS 18.0, *)
struct CarUnlockControl: ControlWidget {
    static let kind = "com.toqdas.control.unlock"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: UnlockCarIntent()) {
                Label("Aç", systemImage: "lock.open.fill")
            }
        }
        .displayName("Arabamı aç")
        .description("Toqdas ile aracın kilidini açar.")
    }
}
