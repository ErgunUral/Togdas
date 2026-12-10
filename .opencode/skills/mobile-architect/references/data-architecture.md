# Data architecture

## Veri katmanları

```
Domain Models (Core)
    ↓
DTO Models (Networking)
    ↓
Entity Models (Persistence)
    ↓
Repository (abstraction)
    ↓
Local Data Source / Remote Data Source
```

## Domain models

- `Vehicle`, `BleTelemetry`, `WatchSnapshot`.
- İş kuralları bu modellerde.
- Codable, Equatable.

## DTO models

- `VehicleTelemetry`, `ClimateStatus`, `ClimateCommandResult`.
- API response mapping.
- `Codable` ile decode.

## Repository pattern

```swift
protocol VehicleRepository {
    func fetch(vin: String) async throws -> Vehicle
    func save(_ vehicle: Vehicle) async throws
}

struct VehicleRepositoryImpl: VehicleRepository {
    let remote: RemoteDataSource
    let local: LocalDataSource
    // ...
}
```

## Local data source

- `UserDefaults`: ayarlar, flag'ler.
- `Keychain`: token, anahtar.
- `FileManager`: dosya (fotoğraf, snapshot).
- `SwiftData` / `Core Data`: yapılandırılmış veri.

## Remote data source

- `ToggAPI`: REST/gRPC.
- `URLSession`: HTTP client.
- `EPDKStationService`: EPDK API.

## Single source of truth

- BLE telemetri: `BleConnection.telemetry`.
- Araç listesi: `GarageModel.vehicles`.
- Yakınlık ayarları: `ProximitySettings` (UserDefaults).
- Komut durumu: `VehicleCommandStatusStore`.

## Cache yönetimi

| Veri | Cache | TTL |
|---|---|---|
| Cloud snapshot | `CloudSnapshotStore` | 5 dk |
| Vehicle state | `VehicleStateSnapshotStore` | 24 saat |
| Charging session | `ChargingSessionStore` | Kalıcı |
| Vehicle photo | `VehiclePhotoStore` | Kalıcı |
| Watch snapshot | `WatchLink` cache | Son bilinen |

## Data freshness

- BLE telemetri: 15 sn taze, 45 sn eski.
- Cloud snapshot: 5 dk.
- Watch snapshot: 45 sn.
- Complication: 1 saat.

## Sensitive data storage

- Token: Keychain (`SessionStore`).
- Phone key: Keychain (`PhoneKeyStore`).
- Sertifika: Keychain (`CertificateCache`).
- VIN: disk snapshot'ta, log'da yok.

## Data validation

- VIN format: alfanumerik.
- RSSI: -100 ile 0 dBm arası.
- Batarya: 0-100%.
- Telemetri: imzalı, timestamp kontrolü.

## Data migration

- `decodeIfPresent` ile backward compatibility.
- `StorageKeys` ile anahtar yönetimi.
- Eski veri formatı → yeni format dönüşümü.

## Toqdas veri katmanı

```
Core/
├── BleTelemetry.swift          # Domain model
├── VehicleStateSnapshot.swift  # Snapshot + store
├── VehiclePhotoStore.swift     # Fotoğraf store
├── CloudSnapshotStore.swift    # Cloud cache
├── ChargingSessionTracker.swift # Şarj oturumu
├── SessionStore.swift          # Token (Keychain)
├── PhoneKeyStore.swift         # Anahtar (Keychain)
├── CertificateCache            # Sertifika (Keychain)
├── WatchSnapshot.swift         # Watch snapshot
└── WatchComplicationStore.swift # Complication (app group)
```