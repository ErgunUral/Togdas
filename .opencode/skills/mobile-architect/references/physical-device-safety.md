# Fiziksel cihaz güvenliği

## Kurallar

Toqdas gibi araç veya fiziksel cihaz kontrolü gerçekleştiren projelerde:

- Mevcut WatchLink mimarisini koru.
- Mevcut yakınlık kurallarını koru.
- Araç kilit durumunu doğru modelle.
- Veri tazeliği kontrollerini koru.
- Açma ve kilitleme guard mekanizmalarını koru.
- Bilinmeyen araç durumunu açık veya kilitli olarak varsayma.
- Güncel olmayan verileri geçerli kabul etme.
- Arka planda araç kontrol komutu gönderilmesini tasarlama.
- Yetkilendirme ve kimlik doğrulama kurallarını koru.
- UI üzerinden güvenlik mekanizmalarının atlanmasına izin verme.
- Siri, Widget, Shortcut veya WatchConnectivity üzerinden mevcut güvenlik kurallarının aşılmasını önle.
- Mevcut olmayan araç API'leri oluşturma.
- Android Foreground Service yaklaşımını iOS'a taşımaya çalışma.
- Araç kontrol komutlarını otomatik tekrar göndermeyi güvenli idempotency mekanizması doğrulanmadıkça önerme.
- Gerçek araç üzerinde kontrol komutu çalıştırma.
- Komut gönderimi ile komut başarısını farklı durumlar olarak modelle.
- Komut sonucunun belirsiz olduğu durumları açıkça tanımla.
- Güvenlik açısından belirsiz durumlarda fail-closed davranışı koru.

## Dokümantasyon

Bu kuralların uygulama mimarisinde hangi bileşenler tarafından sağlandığını dokümante et.

## Güvenlik sınırı

```
UI → ViewModel → Service → Core → BLE/Network → Araç
```

Her katman kendi güvenlik kontrolünü yapar. UI seviyesindeki kontrol yeterli değildir.

## Fail-closed

Güvenlik açısından belirsiz durumlarda:

- Komut gönderilmez.
- Araç durumu "bilinmiyor" gösterilir.
- Yetki yoksa engelle.
- Bağlantı yoksa cache göster.