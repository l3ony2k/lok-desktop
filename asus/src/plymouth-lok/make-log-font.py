"""Trace the 16x32 Terminus bitmaps pixel by pixel into a TrueType font (Plymouth cannot draw bitmap fonts).
Terminus is OFL with a reserved name, so the result is called "Lok Console Mono".
Usage: make-font.py ter-u32n.otb ter-u32b.otb OUTDIR"""
import sys
from fontTools.ttLib import TTFont
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
U = 64  # font units per pixel; 32 px = 2048 units
def rows(g):
    m = g.metrics
    return [[(g.getRow(y, bitDepth=1, metrics=m)[x >> 3] >> (7 - (x & 7))) & 1 for x in range(m.width)] for y in range(m.height)], m
def trace(g):
    pen = TTGlyphPen(None)
    if g is None: return pen.glyph()
    r, m = rows(g); done = set()
    bx = getattr(m, "BearingX", getattr(m, "horiBearingX", 0)); by = getattr(m, "BearingY", getattr(m, "horiBearingY", 0))
    for y, row in enumerate(r):
        for x, v in enumerate(row):
            if not v or (x, y) in done: continue
            x2 = x
            while x2 < len(row) and row[x2] and (x2, y) not in done: x2 += 1
            y2 = y + 1
            while y2 < len(r) and all(r[y2][i] and (i, y2) not in done for i in range(x, x2)): y2 += 1
            done |= {(i, j) for i in range(x, x2) for j in range(y, y2)}
            l, rr, t, b = (bx + x) * U, (bx + x2) * U, (by - y) * U, (by - y2) * U
            pen.moveTo((l, b)); pen.lineTo((l, t)); pen.lineTo((rr, t)); pen.lineTo((rr, b)); pen.closePath()
    return pen.glyph()
for src, style in ((sys.argv[1], "Regular"), (sys.argv[2], "Bold")):
    f = TTFont(src); order = f.getGlyphOrder(); strike = f["EBDT"].strikeData[0]
    line = f["EBLC"].strikes[0].bitmapSizeTable; asc, desc = line.hori.ascender, line.hori.descender
    print(src, "ppem", line.ppemX, line.ppemY, "asc", asc, "desc", desc, "glyphs", len(strike))
    fb = FontBuilder(32 * U, isTTF=True); fb.setupGlyphOrder(order); fb.setupCharacterMap(f.getBestCmap())
    gl = {n: trace(strike.get(n)) for n in order}; fb.setupGlyf(gl)
    glyf = fb.font["glyf"]; fb.setupHorizontalMetrics({n: (16 * U, getattr(glyf[n], "xMin", 0) or 0) for n in order})
    fb.setupHorizontalHeader(ascent=asc * U, descent=-abs(desc) * U)
    fb.setupNameTable({"familyName": "Lok Console Mono", "styleName": style, "licenseDescription": "SIL OFL 1.1; traced from Terminus Font 4.49.1"})
    fb.setupOS2(sTypoAscender=asc * U, sTypoDescender=-abs(desc) * U, sTypoLineGap=0, usWinAscent=asc * U, usWinDescent=abs(desc) * U,
                usWeightClass=700 if style == "Bold" else 400, fsSelection=0x20 if style == "Bold" else 0x40)
    fb.setupPost(isFixedPitch=1); fb.font["head"].macStyle = 1 if style == "Bold" else 0
    fb.save(f"{sys.argv[3]}/LokConsoleMono-{style}.ttf")
