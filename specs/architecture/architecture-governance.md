# Mimari yönetim

**Tarih:** 25.11.2026

## Mimari standartlar

- Kod standartları: SwiftLint, SwiftFormat.
- Mimari kurallar: ADR, fitness function.
- Dependency kuralları: modül bağımlılık grafiği.
- Naming convention: camelCase, PascalCase.
- Dosya organizasyonu: feature-based.

## Mimari fitness functions

- Circular dependency bulunmaması.
- Domain katmanının UI katmanına bağımlı olmaması.
- View katmanının doğrudan network çağrısı yapmaması.
- Hassas bilgilerin kaynak kod içerisinde bulunmaması.
- Kritik komutların güvenlik guard mekanizmalarını kullanması.
- Main thread üzerinde bloklayıcı işlemlerin yapılmaması.

## Mimari review süreci

1. Discovery: Mevcut mimariyi keşfet.
2. Assessment: Mimari kalite değerlendir.
3. Design: Yeni mimari tasarla.
4. Review: Tasarımı incele.
5. Decision: Karar ver.
6. Document: ADR kaydet.
7. Validate: Doğrula.