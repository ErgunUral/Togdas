#!/usr/bin/env python3
"""Toqdas iOS sürücüsü: derle, cihaza kur, argümanla aç, ekran görüntüsü al,
efekt/ayar ekranlarını dokunmadan doğrula, tanı kaydını çek.

Repo kökünden çalıştırın:  python3 .claude/skills/run-toqdas/driver.py <komut>
Çıktılar: .claude/skills/run-toqdas/out/ (git'e girmez).
"""
import argparse, datetime, os, plistlib, subprocess, sys, json

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
DEVICE = os.environ.get("TOQDAS_DEVICE", "00008150-001E425622F8C01C")   # iPhone 17 Pro Max
BUNDLE = "com.toqdas.ios.dev"
TEAM = "2QAL5894CY"
APP = os.path.join(ROOT, "build17/Build/Products/Debug-iphoneos/Toqdas.app")


def run(cmd, check=True, quiet=False):
    if not quiet:
        print("$", " ".join(cmd), flush=True)
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    if check and p.returncode != 0:
        sys.stderr.write(p.stdout[-3000:] + p.stderr[-3000:])
        sys.exit(p.returncode)
    return p


def build(target):
    if target == "watch":
        cmd = ["xcodebuild", "-project", "Toqdas.xcodeproj", "-scheme", "ToqdasWatch",
               "-destination", "generic/platform=watchOS", "-derivedDataPath", "buildWatch",
               "-allowProvisioningUpdates", f"DEVELOPMENT_TEAM={TEAM}", "build"]
    else:
        cmd = ["xcodebuild", "-project", "Toqdas.xcodeproj", "-scheme", "Toqdas",
               "-destination", f"platform=iOS,id={DEVICE}", "-derivedDataPath", "build17",
               "-allowProvisioningUpdates", f"DEVELOPMENT_TEAM={TEAM}", "build"]
    p = run(cmd, check=False)
    errs = [l for l in p.stdout.splitlines() if "error:" in l]
    print("\n".join(errs[:20]))
    ok = "** BUILD SUCCEEDED **" in p.stdout
    print("BUILD", "SUCCEEDED" if ok else "FAILED")
    sys.exit(0 if ok else 1)


def install():
    run(["xcrun", "devicectl", "device", "install", "app", "--device", DEVICE, APP])
    print("kuruldu")


def launch(args):
    cmd = ["xcrun", "devicectl", "device", "process", "launch", "--terminate-existing",
           "--device", DEVICE, BUNDLE]
    if args:
        cmd += ["--"] + args          # '--' olmadan '-lockEffectDemo' devicectl seçeneği sanılır
    run(cmd)


def ss(name):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name if name.endswith(".png") else name + ".png")
    run(["xcrun", "devicectl", "device", "capture", "screenshot", "-d", DEVICE,
         "--destination", path, "-q"], quiet=True)
    return path


def burst(prefix, n):
    return [ss(f"{prefix}_{i:02d}") for i in range(1, n + 1)]


def effect_frames(paths, region=(60, 1550, 1260, 2150)):
    """Son kareyi taban alıp görsel bölgesindeki farkla efektli kareleri bulur.
    2 < fark < 40: efekt; >40: ekran değişti (yükleme/kaydırma)."""
    from PIL import Image, ImageChops, ImageStat
    crops = [Image.open(p).convert("RGB").crop(region) for p in paths]
    base = crops[-1]
    diffs = [round(sum(ImageStat.Stat(ImageChops.difference(c, base)).mean), 1) for c in crops]
    # İlk 3 kare açılış dönemi (parola ekranı/kilit açma geçişi, yükleme) —
    # efekt 2,5 sn'de tetiklenir, bu yüzden 4. kareden önce efekt sayılmaz.
    return diffs, [i + 1 for i, d in enumerate(diffs) if i >= 3 and 2 < d < 40]


def sheet(paths, out, crop=(0, 1350, 1320, 2650), w=330):
    from PIL import Image
    if not paths:
        return None
    ims = [Image.open(p).crop(crop) for p in paths]
    h = int(w * (crop[3] - crop[1]) / (crop[2] - crop[0]))
    s = Image.new("RGB", (w * len(ims), h))
    for k, im in enumerate(ims):
        s.paste(im.resize((w, h)), (k * w, 0))
    s.save(out)
    return out


def demo(kind, frames):
    launch(["-lockEffectDemo", kind])
    paths = burst(f"demo_{kind}", frames)
    from PIL import Image, ImageStat
    if sum(ImageStat.Stat(Image.open(paths[-1]).convert("L")).mean) < 8:
        print(f"{kind}: GEÇERSİZ — ekran kapalı/kilitli (siyah kare). Telefonu açık tutup tekrar deneyin.")
        sys.exit(3)
    diffs, hits = effect_frames(paths)
    print("fark:", diffs)
    # İlk 3 kare açılış/yükleme; sonrasında >40 fark = ekran testten bağımsız
    # değişti (kullanıcı kaydırdı, başka uygulamaya geçti, telefon kilitli).
    noisy = [i + 1 for i, d in enumerate(diffs[3:-1], start=3) if d > 40]
    if len(noisy) > 2:
        print(f"{kind}: GEÇERSİZ — ekran test dışında değişti (kareler {noisy}); "
              "telefon kullanılmıyorken, Araç sekmesi en üstteyken tekrar deneyin.")
        sys.exit(3)
    print(f"{kind}:", "OYNADI" if hits else "OYNAMADI", hits)
    out = sheet([paths[i - 1] for i in hits[:5]] or [paths[-1]], os.path.join(OUT, f"demo_{kind}_sheet.png"))
    print("özet görsel:", out)
    sys.exit(0 if hits else 2)


def settings(page, frames):
    launch(["-openSettings", page])
    paths = burst(f"settings_{page}", frames)
    print("son kare:", paths[-1])


def diag(last):
    os.makedirs(OUT, exist_ok=True)
    dst = os.path.join(OUT, "diag.plist")
    if os.path.exists(dst):
        os.remove(dst)
    run(["xcrun", "devicectl", "device", "copy", "from", "-d", DEVICE,
         "--source", f"/Library/Preferences/{BUNDLE}.plist", "--domain-type", "appDataContainer",
         "--domain-identifier", BUNDLE, "-u", "mobile", "--destination", dst], quiet=True)
    d = plistlib.load(open(dst, "rb"))
    raw = None
    for k, v in d.items():
        if "diagnostic" in k.lower() and isinstance(v, (bytes, bytearray)):
            raw = v
            break
    if raw is None:
        print("tanı kaydı bulunamadı; anahtarlar:", [k for k in d if "ble" in k.lower()][:20])
        return
    events = json.loads(raw)
    print(f"{len(events)} olay; son {last}:")
    for e in events[-last:]:
        ts = e.get("timestamp", 0) + 978307200     # JSONEncoder 2001 epoch → Unix
        print(datetime.datetime.fromtimestamp(ts).strftime("%m-%d %H:%M:%S"), e.get("message", "")[:160])


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build"); b.add_argument("target", nargs="?", default="ios", choices=["ios", "watch"])
    sub.add_parser("install")
    l = sub.add_parser("launch"); l.add_argument("args", nargs=argparse.REMAINDER)
    s = sub.add_parser("ss"); s.add_argument("name", nargs="?", default="ss")
    dm = sub.add_parser("demo"); dm.add_argument("kind", choices=["lock", "unlock", "trunkOpen", "trunkClose"])
    dm.add_argument("--frames", type=int, default=16)
    st = sub.add_parser("settings"); st.add_argument("page", choices=["root", "vehicle", "automation", "effects", "charging", "notifications", "appearance", "help"])
    st.add_argument("--frames", type=int, default=10)
    dg = sub.add_parser("diag"); dg.add_argument("--last", type=int, default=30)
    sub.add_parser("test")
    a = ap.parse_args()
    if a.cmd == "build": build(a.target)
    elif a.cmd == "install": install()
    elif a.cmd == "launch": launch([x for x in a.args if x != "--"])
    elif a.cmd == "ss": print(ss(a.name))
    elif a.cmd == "demo": demo(a.kind, a.frames)
    elif a.cmd == "settings": settings(a.page, a.frames)
    elif a.cmd == "diag": diag(a.last)
    elif a.cmd == "test":
        p = run(["swift", "test"], check=False)
        print([l for l in p.stdout.splitlines() if "Executed" in l][-1:])
        sys.exit(p.returncode)


if __name__ == "__main__":
    main()
