import sys, math, os
from PIL import Image, ImageDraw, ImageFilter, ImageChops
SRC, OUT, KIND = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(OUT, exist_ok=True)
car = Image.open(SRC).convert("RGBA")
W, H = car.size  # 1560x924
BG = (20, 29, 36, 255)
FPS = 30
AMBER = (255, 59, 48) if KIND == "lock" else ((51, 153, 255) if KIND in ("trunkOpen", "trunkClose") else (48, 209, 89))   # efekt rengi (alt ışık, halka, ikon)
SIGNAL = (255, 158, 26)                                          # sinyaller her zaman turuncu
LIGHTS = [(515, 437), (540, 560), (172, 440), (1350, 318), (985, 300)]   # sol far, gündüz/sinyal, sağ far, stop
MIRROR = (905, 250, 1012, 322)   # yakın ayna kutusu
ANCHOR_X = 1005                  # aynanın kapıya bağlandığı yan
HORN = (300, 470)
HOLD = 0.4
DUR = 1.6 if KIND == "unlock" else 2.4
TOTAL = HOLD + DUR + 0.8

def prog(t, a, b): return min(1, max(0, (t - a) / (b - a)))

def frame_state(t):
    if KIND in ("trunkOpen", "trunkClose"):
        hz = 0 <= t < 0.4
        return hz, 0.0, None, t >= 1.9
    if KIND == "lock":
        hz = t < 0.35 or (0.7 <= t < 1.05)
        fold = prog(t, 0.2, 0.9)
        wave = t / 0.6 if 0 <= t < 0.6 else None
        icon = t >= 1.1
    else:
        hz = 0 <= t < 0.4
        fold = 1 - prog(t, 0.2, 0.9)
        wave = None
        icon = t >= 0.9
    if t < 0:
        fold = 0 if KIND == "lock" else 1
        hz, wave, icon = False, None, False
    return hz, fold, wave, icon

import numpy as np
ZX, ZY = 860, 220
poly = [(240,140),(330,125),(470,150),(560,230),(595,300),(560,345),(520,378),(330,345),(92,338),(92,318),(220,268)]
poly = [(ZX + x/4, ZY + y/4) for x, y in poly]
mask = Image.new("L", (W, H), 0); ImageDraw.Draw(mask).polygon(poly, fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(1.2))
# Normalize konvolüsyonla aynanın arkasını komşu piksellerden doldur
a = np.asarray(car).astype(np.float32)
m = np.asarray(mask.filter(ImageFilter.MaxFilter(5))).astype(np.float32) / 255
keep = 1 - m
def _box(arr, r, axis):
    c = np.cumsum(np.pad(arr, [(r+1, r) if i == axis else (0, 0) for i in range(arr.ndim)], mode="edge"), axis=axis)
    hi = np.take(c, range(2*r+1, c.shape[axis]), axis=axis)
    lo = np.take(c, range(0, c.shape[axis]-2*r-1), axis=axis)
    return (hi - lo) / (2*r+1)
def blur(arr, r):
    r = r // 2
    for _ in range(3):
        arr = _box(_box(arr, r, 0), r, 1)
    return arr
num = np.stack([blur(a[..., c] * keep, 14) for c in range(3)], -1)
den = blur(keep, 14)[..., None] + 1e-4
fill = np.clip(num / den, 0, 255)
filled = a.copy(); filled[..., :3] = a[..., :3] * keep[..., None] + fill * m[..., None]
car_empty = Image.fromarray(filled.astype(np.uint8), "RGBA")
mirror_only = car.copy(); mirror_only.putalpha(mask)
bbox = mask.getbbox()
mirror_img = mirror_only.crop(bbox)
HINGE = (992, 312)

def glow(size, color, radius, strength):
    g = Image.new("RGBA", size, (0,0,0,0))
    return g

def light_layer(points, color, alpha):
    layer = Image.new("RGBA", (W, H), (0,0,0,0))
    d = ImageDraw.Draw(layer)
    for (x, y) in points:
        for r, a in ((70, 0.25), (42, 0.5), (20, 0.9), (9, 1.0)):
            c = color if r > 12 else (255, 240, 210)
            d.ellipse((x-r, y-r, x+r, y+r), fill=c + (int(255*a*alpha),))
    return layer.filter(ImageFilter.GaussianBlur(10))

def padlock(d, cx, cy, s, locked, color):
    d.ellipse((cx-s, cy-s, cx+s, cy+s), fill=(0,0,0,150))
    bw, bh = s*0.9, s*0.7
    d.rounded_rectangle((cx-bw/2, cy-bh/2+s*0.15, cx+bw/2, cy+bh/2+s*0.15), radius=s*0.12, fill=color)
    sw = s*0.55; top = cy - s*0.55
    box = (cx-sw/2, top, cx+sw/2, top+sw)
    if locked:
        d.arc(box, 180, 360, fill=color, width=int(s*0.14))
        d.line((cx-sw/2+s*0.06, top+sw/2, cx-sw/2+s*0.06, cy-bh/2+s*0.2), fill=color, width=int(s*0.14))
        d.line((cx+sw/2-s*0.06, top+sw/2, cx+sw/2-s*0.06, cy-bh/2+s*0.2), fill=color, width=int(s*0.14))
    else:
        ob = (box[0]+s*0.35, box[1]-s*0.1, box[2]+s*0.35, box[3]-s*0.1)
        d.arc(ob, 180, 360, fill=color, width=int(s*0.14))
        d.line((ob[2]-s*0.06, top+sw/2-s*0.1, ob[2]-s*0.06, cy-bh/2+s*0.2), fill=color, width=int(s*0.14))

def underglow(t):
    if t < 0 or t >= DUR: return 0.0
    if KIND in ("trunkOpen", "trunkClose"):
        if t < 0.3: return t / 0.3
        if t < 1.8: return 1.0
        return max(0.0, 1 - (t - 1.8) / 0.5)
    if KIND == "lock":
        if t < 0.35 or (0.7 <= t < 1.05): return 1.0
        if t < 1.05: return 0.35
        return max(0.0, 0.35 * (1 - (t - 1.05) / 0.9))
    if t < 0.4: return t / 0.4
    if t < 1.2: return 1.0
    return max(0.0, 1 - (t - 1.2) / 0.4)

# Zemin ışığı şablonu: aracın altında, hafif eğik elips (ön sol aşağı, arka sağ yukarı)
_ug = Image.new("L", (W, H), 0)
_d = ImageDraw.Draw(_ug)
_d.ellipse((170, 560, 1400, 790), fill=255)
_ug = _ug.rotate(7, center=(785, 675), resample=Image.BICUBIC).filter(ImageFilter.GaussianBlur(45))

def underglow_layer(level):
    layer = Image.new("RGBA", (W, H), AMBER + (0,))
    layer.putalpha(_ug.point(lambda v: int(v * 0.95 * level)))
    return layer

HEADS = [(515, 437), (172, 440)]   # ön farlar (yakın ve uzak)
def headlights(t):
    if KIND == "lock":
        if t < 0: return 1.0
        if t >= DUR: return 0.0
        return 1 - min(1, max(0, (t - 1.1) / 0.4))
    if t < 0: return 0.0
    if t >= DUR: return 1.0
    return min(1, max(0, (t - 0.45) / 0.3))

_hmask = Image.new("L", (W, H), 0)
_hd = ImageDraw.Draw(_hmask)
_hd.polygon([(408, 420), (600, 395), (610, 430), (560, 460), (420, 470)], fill=255)   # yakın far grubu
_hd.polygon([(150, 415), (205, 418), (205, 455), (150, 455)], fill=255)               # uzak far
_hmask = _hmask.filter(ImageFilter.GaussianBlur(6))
_beam = Image.new("L", (W, H), 0)
ImageDraw.Draw(_beam).polygon([(470, 445), (160, 450), (-200, 560), (-200, 860), (260, 820)], fill=255)
_beam = _beam.filter(ImageFilter.GaussianBlur(50))

def headlight_layers(img, body, hl):
    # Kapalı far: far camı karartılır; açık: beyaz ışıma + yere düşen hüzme
    if hl < 1:
        dark = ImageEnhanceBrightness(body, 0.28)
        m = _hmask.point(lambda v: int(v * (1 - hl)))
        img.paste(dark, (0, 0), m)
    if hl > 0:
        img.alpha_composite(light_layer(HEADS, (235, 242, 255), 1.0 * hl))
        img.alpha_composite(light_layer(HEADS, (255, 255, 255), 0.7 * hl))
        beam = Image.new("RGBA", (W, H), (235, 242, 255, 0))
        beam.putalpha(_beam.point(lambda v: int(v * 0.42 * hl)))
        img.alpha_composite(beam)

def ImageEnhanceBrightness(im, f):
    from PIL import ImageEnhance
    return ImageEnhance.Brightness(im).enhance(f)

def draw_trunk_loupe(img, t):
    if not (0 <= t < 1.9): return
    fade = min(1.0, t / 0.15, (1.9 - t) / 0.2)
    openness = prog(t, 0.3, 1.6)
    if KIND == "trunkClose": openness = 1 - openness
    R = 135; S = 2 * R
    disk = Image.new("RGBA", (S, S), BG); dd = ImageDraw.Draw(disk)
    # yandan arka görünüm (araç sağa bakan arka)
    dd.polygon([(-10, 205), (-10, 150), (40, 112), (150, 92), (190, 100), (232, 160), (238, 205)], fill=(120, 122, 126, 255))
    dd.polygon([(60, 112), (150, 97), (178, 104), (150, 140), (60, 140)], fill=(40, 46, 52, 255))      # yan cam
    for x in (40, 190):
        dd.ellipse((x - 30, 180, x + 30, 240), fill=(25, 25, 28, 255)); dd.ellipse((x - 14, 196, x + 14, 224), fill=(150, 150, 155, 255))
    import math as _m
    hx, hy = 186, 100                                  # menteşe (tavan arkası)
    ang = _m.radians(-8 - 95 * openness)               # kapalı: aşağı eğik; açık: yukarı
    L = 78
    ex, ey = hx + L * _m.cos(_m.radians(62) + (ang + _m.radians(8))), hy + L * _m.sin(_m.radians(62) + (ang + _m.radians(8)))
    if openness > 0.05:
        dd.polygon([(hx, hy), (232, 160), (226, 175), (200, 175)], fill=(20, 22, 26, 255))         # açılan boşluk
    dd.line((hx, hy, ex, ey), fill=(205, 207, 212, 255), width=14)
    dd.ellipse((ex - 9, ey - 9, ex + 9, ey + 9), fill=(255, 158, 26, 255) if 0 <= t < 0.4 else (200, 40, 40, 255))  # stop
    m = Image.new("L", (S, S), 0); ImageDraw.Draw(m).ellipse((0, 0, S - 1, S - 1), fill=int(255 * fade))
    disk.putalpha(m)
    cx, cy = W - 40 - R, 30 + R
    img.alpha_composite(disk, (cx - R, cy - R))
    ring = Image.new("RGBA", (W, H), (0, 0, 0, 0)); rd = ImageDraw.Draw(ring)
    rd.ellipse((cx - R, cy - R, cx + R, cy + R), outline=(255, 255, 255, int(200 * fade)), width=5)
    rd.line((cx - R * 0.5, cy + R * 0.85, 1340, 330), fill=(255, 255, 255, int(110 * fade)), width=3)
    try:
        from PIL import ImageFont
        font = ImageFont.truetype("/System/Library/Fonts/SFNS.ttf", 40)
    except Exception:
        font = None
    label = "Bagaj açılıyor" if KIND == "trunkOpen" else "Bagaj kapanıyor"
    tw = rd.textlength(label, font=font) if font else 200
    rd.text((cx - R - 18 - tw, 34), label, fill=(255, 255, 255, int(230 * fade)), font=font)
    img.alpha_composite(ring)

n = int(TOTAL * FPS)
for i in range(n):
    t = i / FPS - HOLD
    hz, fold, wave, icon = frame_state(t)
    img = Image.new("RGBA", (W, H), BG)
    ug = underglow(t)
    if ug > 0:
        img.alpha_composite(underglow_layer(ug))
    body = car.copy()
    # Ayna katlanma: kutuyu yamayla kapat, aynayı bağlantı noktasına doğru sıkıştır
    if fold > 0:
        body = car_empty.copy()
        mw, mh = mirror_img.size
        sx, sy = 1 - 0.62 * fold, 1 - 0.15 * fold
        m = mirror_img.resize((max(1, int(mw * sx)), max(1, int(mh * sy))), Image.LANCZOS)
        # menteşe (sağ alt) sabit kalır, ayna kapıya doğru döner
        ox = HINGE[0] - int((HINGE[0] - bbox[0]) * sx)
        oy = HINGE[1] - int((HINGE[1] - bbox[1]) * sy)
        body.alpha_composite(m, (ox, oy))
    img.alpha_composite(body)
    if KIND not in ("trunkOpen", "trunkClose"):
        headlight_layers(img, img.copy(), headlights(t))
    # Ayna yakın çekimi (büyüteç): katlanma/açılma kartta da net görünsün
    lo, hi = (0.0, 1.5) if KIND == "lock" else (0.0, 1.3)
    if KIND in ("trunkOpen", "trunkClose"):
        draw_trunk_loupe(img, t)
    elif lo <= t < hi:
        fade = min(1.0, (t - lo) / 0.15, (hi - t) / 0.2)
        R = 135                                   # büyüteç yarıçapı
        src = (875, 235, 1020, 330)               # ayna bölgesi (145x95)
        zoom = body.crop(src).resize((int(145 * 2.6), int(95 * 2.6)), Image.LANCZOS)
        disk = Image.new("RGBA", (2 * R, 2 * R), BG)
        disk.alpha_composite(zoom, (R - zoom.size[0] // 2, R - zoom.size[1] // 2))
        m = Image.new("L", (2 * R, 2 * R), 0); ImageDraw.Draw(m).ellipse((0, 0, 2 * R - 1, 2 * R - 1), fill=int(255 * fade))
        disk.putalpha(m)
        cx, cy = 40 + R, 30 + R
        img.alpha_composite(disk, (cx - R, cy - R))
        ring = Image.new("RGBA", (W, H), (0, 0, 0, 0)); rd = ImageDraw.Draw(ring)
        rd.ellipse((cx - R, cy - R, cx + R, cy + R), outline=(255, 255, 255, int(200 * fade)), width=5)
        # aynaya giden ince çizgi
        rd.line((cx + R * 0.7, cy + R * 0.7, 905, 270), fill=(255, 255, 255, int(110 * fade)), width=3)
        label = "Ayna katlanıyor" if KIND == "lock" else "Ayna açılıyor"
        try:
            from PIL import ImageFont
            font = ImageFont.truetype("/System/Library/Fonts/SFNS.ttf", 40)
        except Exception:
            font = None
        rd.text((cx + R + 18, cy - 20), label, fill=(255, 255, 255, int(230 * fade)), font=font)
        img.alpha_composite(ring)
    if hz:
        img.alpha_composite(light_layer(LIGHTS, SIGNAL, 1.0))
    if wave is not None:
        ring = Image.new("RGBA", (W, H), (0,0,0,0)); d = ImageDraw.Draw(ring)
        for k in range(3):
            p = min(1, wave + k * 0.22)
            r = 60 + p * 520
            d.ellipse((HORN[0]-r, HORN[1]-r*0.6, HORN[0]+r, HORN[1]+r*0.6), outline=AMBER + (int(220*(1-p)),), width=6)
        img.alpha_composite(ring.filter(ImageFilter.GaussianBlur(1.5)))
    if icon:
        ov = Image.new("RGBA", (W, H), (0,0,0,0)); d = ImageDraw.Draw(ov)
        a = prog(t, 1.9, 2.2) if KIND in ("trunkOpen", "trunkClose") else prog(t, 1.1 if KIND == "lock" else 0.9, 1.4 if KIND == "lock" else 1.2)
        col = AMBER
        if KIND in ("trunkOpen", "trunkClose"):
            cx0, cy0, r0 = W - 230, 190, 125
            d.ellipse((cx0 - r0, cy0 - r0, cx0 + r0, cy0 + r0), fill=(0, 0, 0, 150))
            d.rounded_rectangle((cx0 - 62, cy0 - 62, cx0 + 62, cy0 + 62), radius=18, fill=col + (255,))
            up = KIND == "trunkOpen"
            tip = cy0 - 34 if up else cy0 + 34; base = cy0 + 30 if up else cy0 - 30
            d.line((cx0, base, cx0, tip), fill=(255, 255, 255, 255), width=14)
            d.polygon([(cx0, tip - (14 if up else -14)), (cx0 - 30, tip + (18 if up else -18)), (cx0 + 30, tip + (18 if up else -18))], fill=(255, 255, 255, 255))
        else:
            padlock(d, W - 230, 190, 125, KIND == "lock", col + (255,))
        ov.putalpha(ImageChops.multiply(ov.getchannel("A"), Image.new("L", (W, H), int(255 * a))))
        img.alpha_composite(ov)
    img.convert("RGB").resize((1280, 758), Image.LANCZOS).save(f"{OUT}/f{i:04d}.png")
print(n, "kare")
