"""Membuat assets/fonts/DuneIkon.ttf dan lib/core/theme/dune/dune_icons.dart dari ikon.json.

Pakai: pip install fonttools skia-pathops && python3 tool/dune/buat_ikon.py
Tiap ikon 24x24 dengan garis 1,6 diubah jadi bentuk utuh, supaya bisa dipakai
sebagai IconData biasa.
"""
import json
import pathlib
import re

import pathops
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import SVGPath

ROOT = pathlib.Path(__file__).resolve().parents[2]
UNIT, S = 960, 40  # 24 satuan SVG = 960 satuan font
ICONS = json.loads((ROOT / "tool/dune/ikon.json").read_text())
# Versi terisi untuk kategori yang dipilih sebagai favorit.
FILLED = {"favmalam", "favsiang"}


def outline(body, filled=False):
    total = pathops.Path()
    for element in re.findall(r"<[^>]+?/>", body):
        svg = f'<svg xmlns="http://www.w3.org/2000/svg">{element}</svg>'
        path = pathops.Path()
        # Diperbesar dulu supaya lingkaran kecil tetap bulat saat garisnya dibentuk.
        SVGPath.fromstring(svg).draw(
            TransformPen(path.getPen(glyphSet=None), (S, 0, 0, S, 0, 0))
        )
        if filled or "fill=" in element:
            total.addPath(path)
        path.stroke(1.6 * S, pathops.LineCap.ROUND_CAP, pathops.LineJoin.ROUND_JOIN, 4)
        path.convertConicsToQuads()
        total.addPath(path)
    total.simplify(fix_winding=True)
    pen = TTGlyphPen(None)
    # Garis dasar font di bawah kotak ikon; arah kontur dibalik oleh sumbu y.
    total.draw(TransformPen(Cu2QuPen(pen, 1.0), (1, 0, 0, -1, 0, UNIT)))
    return pen.glyph()


glyphs = {".notdef": TTGlyphPen(None).glyph()}
names = []
for key, icon in ICONS.items():
    glyphs[key] = outline(icon["svg"])
    names.append((key, icon["label"]))
    if key in FILLED:
        glyphs[key + "Isi"] = outline(icon["svg"], filled=True)
        names.append((key + "Isi", icon["label"] + " (terisi)"))

order = list(glyphs)
builder = FontBuilder(UNIT, isTTF=True)
builder.setupGlyphOrder(order)
builder.setupCharacterMap({0xE000 + i: n for i, (n, _) in enumerate(names)})
builder.setupGlyf(glyphs)
glyf = builder.font["glyf"]
builder.setupHorizontalMetrics({n: (UNIT, getattr(glyf[n], "xMin", 0) or 0) for n in order})
builder.setupHorizontalHeader(ascent=UNIT, descent=0)
builder.setupNameTable({"familyName": "DuneIkon", "styleName": "Regular"})
builder.setupOS2(sTypoAscender=UNIT, sTypoDescender=0, usWinAscent=UNIT, usWinDescent=0)
builder.setupPost()
builder.save(ROOT / "assets/fonts/DuneIkon.ttf")

lines = [
    "// Dibuat oleh tool/dune/buat_ikon.py. Jangan diubah dengan tangan.",
    "import 'package:flutter/widgets.dart';",
    "",
    "/// Ikon garis untuk tema Dune (font DuneIkon).",
    "abstract final class DuneIcons {",
]
for i, (name, label) in enumerate(names):
    lines += [
        f"  /// {label}.",
        f"  static const IconData {name} = IconData(0x{0xE000 + i:x}, fontFamily: 'DuneIkon');",
        "",
    ]
lines[-1] = "}"
out = ROOT / "lib/core/theme/dune/dune_icons.dart"
out.parent.mkdir(parents=True, exist_ok=True)
out.write_text("\n".join(lines) + "\n")
print(len(names), "ikon")
