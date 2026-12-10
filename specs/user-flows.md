# Kullanıcı akışları

**Tarih:** 25.11.2026

## 1. Yakınlık otomasyonu açma

1. Kullanıcı araç ekranını açar.
2. Yakınlıkla Kapı Kilidi kartını görür.
3. Kalibrasyon geçersizse anahtar kilitli görünür. Gerekçe: "Yakın ve uzak ölçüm farkı en az 14 dB olmalı."
4. Kullanıcı **Yakında ölç** düğmesine basar.
5. Kullanıcı uzaklaşır.
6. Kullanıcı **Uzakta ölç** düğmesine basar.
7. Kalibrasyon geçerli olursa anahtar açılır.
8. Kullanıcı anahtarı açar, onayda **Etkinleştir** der.
9. Yakınlaşma: açma gönderilir (teyitli uzaklaşma + yeni yaklaşma gerekir).
10. Uzaklaşma: kilitleme gönderilir (kapılar kapalı ve araç beklemedeyse).

## 2. Saat kurulum durumu (FD-WCH-01)

1. Kullanıcı iPhone'da araç ekranını açar.
2. Saat kurulum durumu kartı görünür.
3. `toqdas.watch.sync.v1` okunur.
4. Kurulu/eşleşmiş/erişilebilir/outcome gösterilir.
5. Kayıt yoksa "Henüz eşitleme yok" gösterilir.

## 3. Tanı özeti (FD-DIAG-01)

1. Kullanıcı CommandView veya Ayarlar'da tanı özeti açar.
2. BLEDiagnosticReport ve WatchDiagnostics okunur.
3. Düz metin listesi gösterilir.
4. PII/VIN yazılmaz.

## 4. Son komut intent (FD-SIRI-01)

1. Kullanıcı Siri ile "son komut" sorar.
2. VehicleCommandStatusStore okunur.
3. 24 saat içindeyse komut ve doğrulama durumu döndürülür.
4. Eski veya yoksa "Son komut bulunamadı" döndürülür.

## 5. Canlı şarj (FD-LA-01) [POC]

1. Şarj hedefi aktifken Live Activity başlatılır.
2. Hedefe kalan yüzde gösterilir.
3. Hedef aşılınca bildirim düşer.
4. ActivityKit entitlement gerekli. [POC-GEREKLİ]

## 6. Yakınlık döngüsü guard (IMP-PRX-01)

1. Kullanıcı yaklaşıp uzaklaşır.
2. Guard farSeenInCycle = true yazar.
3. Yeni yaklaşma gelir.
4. Guard unlockTicket kontrol eder.
5. Ticket kullanılmamışsa açma gönderilir.
6. Oturum yenilenirse guard sıfırlanır (mevcut davranış).
7. [IMP-PRX-03] Guard durumu UserDefaults'a yazılır.

## 7. Geofence akışı (mevcut)

1. Kullanıcı ev konumu ayarlar.
2. Yarıçap seçer.
3. Konum izni "Her zaman" verir.
4. Bölgeye girince/çıkınca uygulama uyanır.
5. Komut READY + taze telemetri koşuluna tabidir.
6. Arka planda komut gönderilmez.

## 8. Arka plan yakınlık algısı (mevcut)

1. Uygulama arka plana geçer.
2. ProximityDetectionMonitor yalnız algılar.
3. Geçişler günlüğe yazılır.
4. Bildirim düşer.
5. Kapı komutu gönderilmez.
