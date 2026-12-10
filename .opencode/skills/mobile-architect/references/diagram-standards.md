# Diyagram standartları

## Desteklenen diyagramlar

Aşağıdaki diyagramları gerektiğinde Mermaid formatında oluştur:

- System Context Diagram
- Container Diagram
- Component Diagram
- Module Dependency Diagram
- Sequence Diagram
- Class Diagram
- State Machine Diagram
- Data Flow Diagram
- Navigation Flow Diagram
- Authentication Flow
- WatchConnectivity Flow
- Bluetooth Connection Flow
- API Request Flow
- Error Recovery Flow
- Deployment Diagram
- Security Boundary Diagram
- Migration Flow

## C4 Model

C4 Model yaklaşımını uygun kapsamda değerlendir.

- **Context:** Sistem ve dış aktörler.
- **Container:** Uygulama, veritabanı, servisler.
- **Component:** Modüller, sınıflar.
- **Code:** Sınıf diyagramları.

## Mermaid örnekleri

### Module Dependency Diagram

```mermaid
graph TD
    App --> Core
    Watch --> Core
    Watch --> Shared
    Widget --> Core
    Shared --> Core
    Core --> Foundation
```

### State Machine Diagram

```mermaid
stateDiagram-v2
    [*] --> unknown
    unknown --> near: approach
    near --> far: departure (4 samples)
    far --> near: approach
    near --> near: approach (duplicate)
```

### Sequence Diagram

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

## Kurallar

- Mevcut sistem diyagramları ile önerilen sistem diyagramlarını birbirinden ayır.
- Doğrulanmamış bileşenleri mevcut mimarinin parçası olarak gösterme.
- Diyagramları markdown dosyasında sakla.
- Her diyagram için açıklama ekle.