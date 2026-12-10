# watchOS Review Checklist

## WCSession

- [ ] Session activation kontrol edildi
- [ ] Reachability kuralları belirlendi
- [ ] Message delivery hata yönetimi var
- [ ] Application context kuyruklanıyor
- [ ] Duplicate message dedupe var
- [ ] Stale data kontrolü var

## Watch app

- [ ] Watch araca BLE açmıyor
- [ ] Komutlar iPhone üzerinden gider
- [ ] Snapshot cache var
- [ ] Complication VIN'siz
- [ ] Battery consumption optimize

## Complication

- [ ] 4 aile destekleniyor
- [ ] Timeline provider var
- [ ] Salt okunur
- [ ] App group kullanılıyor

## watchOS lifecycle

- [ ] scenePhase kontrolü var
- [ ] onAppear/onDisappear var
- [ ] onChange(of: scenePhase) var
- [ ] Background handling var

## Erişilebilirlik

- [ ] VoiceOver etiketleri var
- [ ] Dynamic Type destekleniyor
- [ ] Reduce Motion destekleniyor

## Test

- [ ] Watch build başarılı
- [ ] WCSession fiziksel cihazda test edildi
- [ ] Complication kadran testi yapıldı