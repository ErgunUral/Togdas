# Kilit efekti videoları (yapay zekâsız, Mac'te)

Araç görselinden kilitleme/açma videosu üretir: turuncu sinyaller (far, stop,
ayna), ayna katlanma + yakın çekim penceresi, araç altı ışık (kilit kırmızı,
açma yeşil), korna halkası, son kilit ikonu. Konumlar `grey.webp` (1560x924)
sistem görseline göre ayarlıdır; kullanıcı fotoğrafı için yeniden ölçülmeli.

```sh
python3 -c "from PIL import Image; Image.open('App/Assets/vehicle-colors/grey.webp').convert('RGBA').save('/tmp/grey.png')"
python3 Scripts/lock-effect-video/render.py /tmp/grey.png /tmp/frames_lock lock
python3 Scripts/lock-effect-video/render.py /tmp/grey.png /tmp/frames_unlock unlock
python3 Scripts/lock-effect-video/render.py /tmp/grey.png /tmp/frames_topen trunkOpen    # bagaj: mavi alt ışık + kapak yakın çekimi
python3 Scripts/lock-effect-video/render.py /tmp/grey.png /tmp/frames_tclose trunkClose
swiftc -O Scripts/lock-effect-video/encode.swift -o /tmp/encode
/tmp/encode /tmp/frames_lock lock-effect-lock-<VIN>.mov
/tmp/encode /tmp/frames_unlock lock-effect-unlock-<VIN>.mov
/tmp/encode /tmp/frames_topen lock-effect-trunk-open-<VIN>.mov
/tmp/encode /tmp/frames_tclose lock-effect-trunk-close-<VIN>.mov
```

Telefona: uygulamada Kilit efekti → Önizle · ayarla → video seç, ya da
`devicectl device copy to … "Library/Application Support/LockEffectVideos/<dosya>"`.
Cihazda deneme (DEBUG): `devicectl device process launch … com.toqdas.ios.dev -- -lockEffectDemo lock|unlock|trunkOpen|trunkClose`.
