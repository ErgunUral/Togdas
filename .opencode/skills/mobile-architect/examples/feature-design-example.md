# Feature design örneği

## F-VEH-05 Araç fotoğrafı

### Architecture ID
ARCH-VPH-01

### Feature objective
Kullanıcı seçili aracına kendi fotoğrafını ekleyip dashboard'da görebilsin.

### Technical scope
- VIN başına yerel fotoğraf store.
- PhotosPicker ile seçim.
- Dashboard vehicle tab'da gösterim.

### Affected platforms
- iOS

### Affected modules
- Core, App

### Required frameworks
- SwiftUI, PhotosUI, UIKit

### Data flow
```
PhotosPicker → UIImage → VehiclePhotoStore → file system
DashboardView → VehiclePhotoStore → UIImage → VehiclePhotoCard
```

### State management
- `@State var vehiclePhoto: UIImage?`
- `@State var vehiclePhotoBusy = false`

### Security boundaries
- VIN dosya adında sanitize edilir.
- PII/VIN loglanmaz.
- Yerel depolama, bulut yok.

### Concurrency strategy
- `Task.detached` ile yükleme.
- `MainActor.run` ile UI güncelleme.

### Testability
- VehiclePhotoStore unit test (6 test).
- UI test: Not Run (PhotosPicker).

### Architecture decision
ADR-0002: VIN başına yerel fotoğraf store.

### Implementation readiness
- [x] ARCHITECTURE APPROVED
- [x] SECURITY REVIEWED
- [x] TESTABILITY VERIFIED