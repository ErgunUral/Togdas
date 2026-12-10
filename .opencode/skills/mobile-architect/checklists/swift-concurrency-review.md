# Swift Concurrency Review Checklist

## Actor isolation

- [ ] UI güncellemeleri @MainActor ile
- [ ] Paylaşılan mutable state actor ile izole
- [ ] @Published property'ler MainActor'da
- [ ] nonisolated kullanım kontrol edildi

## Sendable

- [ ] Value types otomatik Sendable
- [ ] Class'lar final + Sendable
- [ ] @unchecked Sendable geçici (borç)
- [ ] Sendable uyumsuzluğu yok

## Task yönetimi

- [ ] Task iptal kontrolü var
- [ ] store(in: &cancellables) kullanılıyor
- [ ] Task leak yok
- [ ] Structured concurrency tercih ediliyor

## Continuation

- [ ] withCheckedContinuation kullanılıyor
- [ ] resume yalnız bir kez çağrılıyor
- [ ] İptal handling var

## Main thread

- [ ] Main thread blocking yok
- [ ] Ağ isteği async/await ile
- [ ] @MainActor kullanılıyor
- [ ] Instruments ile doğrulandı

## Thread Sanitizer

- [ ] Thread Sanitizer çalıştırıldı
- [ ] Data race yok
- [ ] Main Thread Checker aktif

## Swift 6

- [ ] swift-tools-version: 6.0
- [ ] SWIFT_VERSION=6.0
- [ ] Strict concurrency checking
- [ ] @unchecked Sendable borcu takip ediliyor