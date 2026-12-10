# Mimari diyagramlar

**Tarih:** 25.11.2026

## Modül bağımlılık diyagramı

```mermaid
graph TD
    App --> Core
    Watch --> Core
    Watch --> Shared
    Widget --> Core
    Shared --> Core
    Core --> Foundation
```

## State machine diyagramı

```mermaid
stateDiagram-v2
    [*] --> unknown
    unknown --> near: approach
    near --> far: departure (4 samples)
    far --> near: approach
    near --> near: approach (duplicate)
```

## Sequence diyagramı

```mermaid
sequenceDiagram
    participant iPhone
    participant Watch
    participant Car
    iPhone->>Watch: publish(snapshot)
    Watch->>iPhone: request(lock)
    iPhone->>Car: BLE lock command
    Car-->>iPhone: ACK
    iPhone->>Watch: result (verified)
```

## Data flow diyagramı

```mermaid
graph LR
    View --> ViewModel --> Repository --> DataSource
```

## Navigation flow diyagramı

```mermaid
graph TD
    Home --> Detail
    Home --> Settings
    Home --> Commands
```

## Authentication flow

```mermaid
sequenceDiagram
    participant User
    participant App
    participant Server
    User->>App: Login
    App->>Server: OAuth PKCE
    Server-->>App: Token
    App->>App: Store in Keychain
```

## WatchConnectivity flow

```mermaid
sequenceDiagram
    participant iPhone
    participant Watch
    iPhone->>Watch: updateApplicationContext
    Watch->>iPhone: request(lock)
    iPhone->>Watch: transferUserInfo(result)
```

## Error recovery flow

```mermaid
graph TD
    Error --> Classify
    Classify --> NetworkError
    Classify --> AuthError
    Classify --> BLEError
    NetworkError --> Retry
    AuthError --> ReLogin
    BLEError --> Reconnect
```