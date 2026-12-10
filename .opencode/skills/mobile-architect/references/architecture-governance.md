# Mimari yönetim

## Mimari standartlar

- Kod standartları: SwiftLint, SwiftFormat.
- Mimari kurallar: ADR, fitness function.
- Dependency kuralları: modül bağımlılık grafiği.
- Naming convention: camelCase, PascalCase.
- Dosya organizasyonu: feature-based.

## Mimari fitness functions

Mimari kuralların sürdürülebilirliğini sağlamak için doğrulanabilir fitness function önerileri oluştur.

Örnek kontrol alanları:

- Circular dependency bulunmaması.
- Domain katmanının UI katmanına bağımlı olmaması.
- View katmanının doğrudan network çağrısı yapmaması.
- Hassas bilgilerin kaynak kod içerisinde bulunmaması.
- Kritik komutların güvenlik guard mekanizmalarını kullanması.
- Main thread üzerinde bloklayıcı işlemlerin yapılmaması.
- Modül sınırlarının korunması.
- API sözleşmelerinin doğrulanması.
- Test edilebilir bileşenlerin bulunması.
- Güvenlik açısından kritik iş kurallarının testlerle karşılanması.

## Mimari review süreci

1. **Discovery:** Mevcut mimariyi keşfet.
2. **Assessment:** Mimari kalite değerlendir.
3. **Design:** Yeni mimari tasarla.
4. **Review:** Tasarımı incele.
5. **Decision:** Karar ver.
6. **Document:** ADR kaydet.
7. **Validate:** Doğrula.

## Architecture compliance

- Kod review'da mimari uyumluluk kontrolü.
- CI/CD'de fitness function çalıştırma.
- Pull request'te mimari değişiklik kontrolü.
- ADR onayı.

## Mimari yönetim raporu

```markdown
# Architecture Governance Report

**Tarih:** YYYY-MM-DD

## Uyumluluk durumu
- Architecture consistency: XX%
- Modularity: XX%
- Security compliance: XX%
- Testability: XX%

## İhlaller
| Kural | Dosya | Açıklama |
|---|---|---|

## Öneriler
- ...
```