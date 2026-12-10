# Geri alma politikası

## Temel ilkeler

- Kullanıcının mevcut Git değişikliklerini ezme.
- `git reset --hard` veya benzeri yıkıcı komutlar çalıştırma.
- İzinsiz dosya silme.
- İzinsiz commit, push veya release işlemi yapma.
- Geri alma yalnızca kendi uyguladığın değişiklikler için.

## Geri alma senaryoları

### Build başarısız
- Son uygulanan değişikliği geri al.
- `git stash` ile geçici olarak sakla.
- Build'i yeniden çalıştır.
- Hata devam ediyorsa bir önceki değişikliği de geri al.

### Test başarısız
- Yeni eklenen testleri kontrol et.
- Production kodu hatası varsa düzelt.
- Test kodu hatası varsa düzelt.
- Regresyon varsa geri al.

### Yeni hata oluştu
- Sadece son uygulanan değişikliği analiz et.
- Değişikliği geri al.
- Yeniden analiz et.
- Alternatif düzeltme uygula.

### Güvenlik açığı tespit edildi
- Güvenlik açığını hemen raporla.
- Güvenlik politikasını değiştiren düzeltmeyi geri al.
- Kullanıcı onayı bekle.

## Geri alma komutları

```bash
# Son değişikliği geri al (staged değil)
git checkout -- <file>

# Son commit'i geri al (commit kalır, değişiklikler korunur)
git reset --soft HEAD~1

# Değişiklikleri geçici sakla
git stash

# Geri yükle
git stash pop

# Belirli bir commit'e dön (sadece inceleme, değişiklik yapma)
git checkout <commit> -- <file>
```

## Yıkıcı komutlar (YASAK)

- `git reset --hard`
- `git clean -fd`
- `git push --force`
- `rm -rf` (proje dizininde)
- `git checkout .` (tüm değişiklikleri siler)

## Rollback log

Her geri alma işlemi `specs/healing/rollback-log.md`'ye kaydedilir:

```markdown
## HEAL-20261125-001 Rollback

- **Tarih:** 25.11.2026
- **Dosya:** App/DashboardView.swift
- **Neden:** Build başarısız
- **Komut:** git checkout -- App/DashboardView.swift
- **Sonuç:** Build başarılı
- **Alternatif:** Daha küçük değişiklik ile tekrar dene
```

## Değişiklik koruma

- Kullanıcının mevcut değişikliklerini koru.
- `git diff` ile değişiklikleri kontrol et.
- Staged değişiklikleri kontrol et: `git diff --cached`.
- Untracked dosyaları kontrol et: `git status --short`.
- Geri alma öncesi mevcut durumu kaydet.

## Geri alma karar ağacı

1. Build başarısız → son değişikliği geri al.
2. Test başarısız → test ve production kodu kontrol et, gerekirse geri al.
3. Yeni hata → son değişikliği geri al, analiz et.
4. Güvenlik açığı → hemen raporla, onay bekle.
5. Performans regresyonu → profiling yap, gerekirse geri al.

Her geri alma işlemi sonrası build ve test çalıştır.