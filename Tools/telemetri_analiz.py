#!/usr/bin/env python3
"""Toqdas imzalı telemetri analizi.

Telefon tanı kaydındaki `telemetry_raw` satırlarını çözer:
- bilinen alanları gösterir (kilit, kapılar, bagaj, güç durumu, sayaç),
- bilinmeyen baytların (0-1, 8-13, 16+) değişimini sayar ve zamanla gösterir,
- isteğe bağlı CSV çıktısı verir.

Girdi (biri):
  --plist  telefonun Library/Preferences plist'i (devicectl ile kopyalanır)
  --json   tanı listesi JSON dosyası (`[{"timestamp":..., "message":...}]`)

Zaman damgası telefon tanı kaydında Apple referans zamanıdır (1 Ocak 2001).

Örnek:
  python3 -I Tools/telemetri_analiz.py --plist ~/.toqdas/watch-logs/phone/com.toqdas.ios.dev.plist
  python3 -I Tools/telemetri_analiz.py --plist ... --csv /tmp/telemetri.csv
"""

from __future__ import annotations

import argparse
import csv
import datetime as dt
import json
import plistlib
import re
import sys
from collections import Counter

DIAG_KEY = "toqdas.ble.diagnostics.v1"
APPLE_EPOCH_OFFSET = 978307200  # 2001-01-01 → Unix
RAW_RE = re.compile(
    r"telemetry_raw · (\d+) bayt · ((?:[0-9A-F]{2} ?)+) · sayaç=(\d+)"
)
LOCK_NAMES = {1: "kilitli", 2: "kilit açık"}
POWER_NAMES = {2: "bekleme", 3: "aksesuar", 4: "hazır"}
KNOWN = {2, 3, 4, 5, 6, 7, 14, 15}  # 15 sayaç
COUNTER = 15


def load_items(args: argparse.Namespace) -> list[dict]:
    if args.plist:
        with open(args.plist, "rb") as f:
            d = plistlib.load(f)
        raw = d.get(DIAG_KEY)
        if raw is None:
            sys.exit(f"'{DIAG_KEY}' anahtarı plist içinde yok")
        text = raw.decode("utf-8", "replace") if isinstance(raw, bytes) else str(raw)
    else:
        with open(args.json, encoding="utf-8") as f:
            text = f.read()
    return json.loads(text)


def to_local(ts: float) -> str:
    return (dt.datetime.fromtimestamp(ts + APPLE_EPOCH_OFFSET)).strftime("%Y-%m-%d %H:%M:%S")


def parse_packets(items: list[dict]) -> list[dict]:
    packets = []
    for e in items:
        m = RAW_RE.search(e.get("message", ""))
        if not m:
            continue
        length = int(m.group(1))
        data = bytes(int(x, 16) for x in m.group(2).split())
        packets.append(
            {
                "ts": e["timestamp"],
                "when": to_local(e["timestamp"]),
                "length": length,
                "bytes": data,
                "counter": int(m.group(3)),
            }
        )
    packets.sort(key=lambda p: p["ts"])
    return packets


def describe(b: bytes) -> dict:
    def at(i: int) -> int | None:
        return b[i] if i < len(b) else None

    locked = at(2)
    doors = [at(i) for i in (3, 4, 5, 6)]
    open_doors = sum(1 for d in doors if d)
    trunk = at(7)
    power = at(14)
    return {
        "kilit": LOCK_NAMES.get(locked, f"bilinmiyor({locked})"),
        "kapı_açık": open_doors,
        "bagaj": "açık" if trunk else "kapalı",
        "güç": POWER_NAMES.get(power, f"bilinmiyor({power})"),
    }


def unknown_byte_changes(packets: list[dict]) -> tuple[Counter, dict]:
    """Sayaç hariç, her bilinmeyen baytın kaç kez değiştiğini ve ilk değişimleri döndürür."""
    changes: Counter = Counter()
    events: dict[int, list[tuple[str, int, int]]] = {}
    prev = None
    for p in packets:
        b = p["bytes"]
        if prev is not None and len(b) == len(prev):
            for i in range(len(b)):
                if i in KNOWN or prev[i] == b[i]:
                    continue
                changes[i] += 1
                events.setdefault(i, []).append((p["when"], prev[i], b[i]))
        prev = b
    return changes, events


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    src = ap.add_mutually_exclusive_group(required=True)
    src.add_argument("--plist")
    src.add_argument("--json")
    ap.add_argument("--csv", help="çözülmüş satırları bu CSV dosyasına yaz")
    ap.add_argument("--son", type=int, default=20, help="zaman çizelgesinde gösterilecek son paket sayısı")
    args = ap.parse_args()

    packets = parse_packets(load_items(args))
    if not packets:
        sys.exit("telemetry_raw satırı bulunamadı (uygulama bu sürümle çalıştırılmış mı?)")

    print(f"Paket sayısı: {len(packets)}  ({packets[0]['when']} → {packets[-1]['when']})")
    lengths = Counter(p["length"] for p in packets)
    print("Paket uzunlukları:", dict(lengths))

    print("\nSon paketler (bilinen alanlar):")
    for p in packets[-args.son:]:
        d = describe(p["bytes"])
        print(f"  {p['when']}  sayaç={p['counter']:3d}  kilit={d['kilit']:<10} "
              f"kapı_açık={d['kapı_açık']}  bagaj={d['bagaj']:<6} güç={d['güç']}")

    changes, events = unknown_byte_changes(packets)
    print("\nBilinmeyen baytların değişim sayısı (sayaç hariç):")
    if not changes:
        print("  değişim yok")
    for i in sorted(changes):
        vals = sorted({p["bytes"][i] for p in packets if len(p["bytes"]) > i})
        print(f"  byte {i:2d}: {changes[i]} değişim, görülen değerler {len(vals)} adet")
        for when, old, new in events[i][-5:]:
            print(f"      {when}  {old:02X} → {new:02X}")

    if args.csv:
        with open(args.csv, "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            header = ["zaman", "sayaç"] + [f"b{i}" for i in range(max(len(p["bytes"]) for p in packets))]
            w.writerow(header)
            for p in packets:
                w.writerow([p["when"], p["counter"]] + [f"{x:02X}" for x in p["bytes"]])
        print(f"\nCSV yazıldı: {args.csv}")


if __name__ == "__main__":
    main()
