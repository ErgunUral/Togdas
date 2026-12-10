# Architecture fitness functions

## Tanım

Architecture fitness functions, mimari kuralların otomatik olarak doğrulanmasını sağlayan testlerdir.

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

## Fitness function implementasyonu

### Swift

```swift
// Circular dependency kontrolü
func testNoCircularDependencies() {
    let modules = ["Core", "App", "Watch", "Widget"]
    for module in modules {
        let dependencies = getDependencies(module)
        XCTAssertFalse(dependencies.contains(module))
    }
}
```

### Xcode build phase

```bash
# SwiftLint ile architecture rules
swiftlint --config .swiftlint.yml
```

### CI/CD

```yaml
# GitHub Actions
- name: Architecture Fitness
  run: |
    swiftlint --config .swiftlint.yml
    swift test --no-parallel
```

## Fitness function raporu

```markdown
# Architecture Fitness Report

**Tarih:** YYYY-MM-DD

## Sonuçlar

| Kural | Durum | Açıklama |
|---|---|---|
| Circular dependency | ✅ | Yok |
| Domain → UI bağımlılığı | ✅ | Yok |
| View → Network çağrısı | ✅ | Yok |
| PII loglama | ✅ | Yok |
| Main thread blocking | ✅ | Yok |

## İhlaller
- İhlal 1

## Öneriler
- Öneri 1
```