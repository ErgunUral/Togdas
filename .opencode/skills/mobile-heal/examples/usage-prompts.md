# Kullanım promptları

## SCAN

```text
@mobile-heal SCAN

Toqdas iOS projesinin tamamını analiz et. Hata ve riskleri raporla.
Kaynak kodu değiştirme.
```

## BUILD-HEAL

```text
@mobile-heal BUILD-HEAL

Toqdas iOS projesinde build hatalarını tara ve gider.
```

## TEST-HEAL

```text
@mobile-heal TEST-HEAL

Toqdas iOS projesinde başarısız testleri analiz et ve gerçek hata nedenlerini düzelt.
```

## CRASH-HEAL

```text
@mobile-heal CRASH-HEAL

Toqdas iOS projesinde crash ve runtime hatalarını gider.
```

## SECURITY-HEAL

```text
@mobile-heal SECURITY-HEAL

Toqdas iOS projesinde güvenlik açıklarını analiz et ve güvenli düzeltmeler uygula.
```

## PERFORMANCE-HEAL

```text
@mobile-heal PERFORMANCE-HEAL

Toqdas iOS projesinde ölçülebilir performans sorunlarını gider.
```

## WATCH-HEAL

```text
@mobile-heal WATCH-HEAL

Toqdas watchOS projesinde WatchConnectivity sorunlarını gider.
```

## FULL-HEAL

```text
@mobile-heal FULL-HEAL

Toqdas iOS projesinin tamamında analiz, güvenli düzeltme ve regresyon doğrulaması gerçekleştir.
```

## VERIFY

```text
@mobile-heal VERIFY

Önceden uygulanan düzeltmeleri doğrula.
```

## Belirli bir hata için

```text
@mobile-heal DIAGNOSE

Toqdas iOS projesinde "Bağlantı komut tamamlanmadan kapandı" hatasının kök nedenini araştır.
```

## Güvenlik odaklı

```text
@mobile-heal SECURITY-HEAL

Toqdas iOS projesinde PII/VIN loglama ve güvenlik guard'larını kontrol et.
```

## Performans odaklı

```text
@mobile-heal PERFORMANCE-HEAL

Toqdas iOS projesinde memory leak ve battery consumption sorunlarını gider.
```

## Test odaklı

```text
@mobile-heal TEST-HEAL

Toqdas iOS projesinde flaky testleri ve test izolasyon sorunlarını gider.
```

## watchOS odaklı

```text
@mobile-heal WATCH-HEAL

Toqdas watchOS projesinde WCSession activation ve reachability sorunlarını gider.
```