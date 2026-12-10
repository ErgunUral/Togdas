# Mimari fitness functions

**Tarih:** 25.11.2026

## Fitness function kategorileri

### Dependency rules
- Circular dependency bulunmaması.
- Domain katmanının UI katmanına bağımlı olmaması.
- View katmanının doğrudan network çağrısı yapmaması.
- Core modülünün App modülüne bağımlı olmaması.

### Security rules
- Hassas bilgilerin kaynak kod içerisinde bulunmaması.
- Kritik komutların güvenlik guard mekanizmalarını kullanması.
- PII loglama yapılmaması.
- Keychain kullanımı (UserDefaults yerine).

### Performance rules
- Main thread üzerinde bloklayıcı işlemlerin yapılmaması.
- Gereksiz re-render engellenmesi.
- Ağ isteği deduplication.

### Module rules
- Modül sınırlarının korunması.
- Public interface tanımlanması.
- Forbidden dependency kontrolü.

### Testability rules
- Test edilebilir bileşenlerin bulunması.
- Protocol abstraction kullanımı.
- Dependency injection kullanımı.

### Architecture rules
- API sözleşmelerinin doğrulanması.
- Güvenlik açısından kritik iş kurallarının testlerle karşılanması.
- State machine geçişlerinin doğrulanması.