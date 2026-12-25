#!/usr/bin/env python3
"""Kontras teks dari gambar render: kontras.py L07-malam.png L07-malam.json

Latar di balik tiap teks diambil dari cincin piksel di sekeliling kotaknya,
pada titik yang paling merugikan (persentil 95 paling terang untuk teks
terang, paling gelap untuk teks gelap). Rumus kontras WCAG.
"""
import json
import sys

from PIL import Image

SCALE = 2


def lum(rgb):
    def lin(c):
        c /= 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    r, g, b = rgb
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)


def ratio(a, b):
    hi, lo = max(a, b), min(a, b)
    return (hi + 0.05) / (lo + 0.05)


def main(png, meta):
    im = Image.open(png).convert("RGB")
    px = im.load()
    for item in json.load(open(meta)):
        l, t, r, b = [int(round(v * SCALE)) for v in item["rect"]]
        if t >= im.height - 260 or b <= 0:
            continue  # di balik bilah navigasi atau di luar layar
        ring = []
        for x in range(l - 6, r + 6):
            for y in range(t - 6, b + 6):
                inside = l - 1 <= x <= r and t - 1 <= y <= b
                if inside or not (0 <= x < im.width and 0 <= y < im.height):
                    continue
                ring.append(px[x, y])
        if not ring:
            continue
        ring.sort(key=lum)
        cr, cg, cb, ca = item["color"]
        light = lum((cr * 255, cg * 255, cb * 255)) > 0.2
        bg = ring[int(len(ring) * (0.95 if light else 0.05))]
        fg = tuple(c * 255 * ca + q * (1 - ca) for c, q in zip((cr, cg, cb), bg))
        value = ratio(lum(fg), lum(bg))
        name = item["text"].replace("\n", " ")[:34]
        print(f"{value:5.1f}  y={item['rect'][1]:5.0f}  {name}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
