# ADR örneği

## ADR-0001: Modüler mimari

**Tarih:** 2026-11-25  
**Durum:** ACCEPTED

### Bağlam

Toqdas iOS projesi modüler monolit yapıda. Core SPM testli, App SwiftUI, Watch ve Widget ayrı target.

### Problem

Modül sınırları ve bağımlılık kuralları dokümante edilmemiş.

### Kısıtlar

- iOS 16+ hedef.
- Swift 6 uyumluluk.
- Mevcut testler kırılmamalı.

### Karar sürücüleri

- Test edilebilirlik.
- Modül bağımlılık kuralları.
- Aşamalı geçiş.

### Değerlendirilen alternatifler

1. **Monolit:** Mevcut yapı, test edilebilirlik düşük.
2. **Modüler (SPM):** Modül sınırları, test edilebilirlik yüksek.

### Seçilen karar

Modüler mimari (SPM) ile devam. Core, App, Watch, Widget, Shared modülleri.

### Gerekçe

Mevcut yapı zaten modüler. SPM ile test edilebilirlik sağlanıyor.

### Avantajlar

- Test edilebilirlik.
- Modül bağımlılık kuralları.
- Aşamalı geçiş.

### Dezavantajlar

- pbxproj yönetimi.
- Modül sınırları korunmalı.

### Güvenlik etkisi

Güvenlik mekanizmaları Core'da, modül sınırları korunur.

### Performans etkisi

Modül sınırları performansı etkilemez.

### Test edilebilirlik etkisi

Yüksek. SPM ile test edilebilir.

### Migration etkisi

Aşamalı geçiş. Mevcut yapı korunur.

### Sonuçlar

Modüler mimari ile devam. ADR kaydı oluşturuldu.

### Doğrulama kriterleri

- Build başarılı.
- Testler geçiyor.
- Modül bağımlılık kuralları korunuyor.

### İlgili feature ID'ler

- Tüm feature'lar.

### İlgili gereksinimler

- Tüm gereksinimler.

### Superseded ADR

- Yok.

### Review tarihi

2026-11-25