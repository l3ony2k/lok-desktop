"""Build "Lok Carbon": IBM Carbon icons reachable through Material Symbols names.

Same idea as build_lok_icons.py (Tabler), but drawn from Carbon's 32 px SVGs. The em is
the 32 px grid exactly, so an icon laid out at 32 device px has its strokes on whole pixels
(20 logical px at scale 1.6, 16 at scale 2).
Usage: uv run --with fonttools --with skia-pathops build_lok_carbon.py <carbon svg/32 dir> <out ttf>
Carbon icons: Apache-2.0, (c) IBM. Mapping: carbon-map.py. "name/x" = modified glyph, see variant().
"""
import math, re, sys
import xml.etree.ElementTree as ET
import pathops
from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.misc.transform import Transform
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import SVGPath

src, out = sys.argv[1:3]
FAMILY, UPM, U = "Lok Carbon", 2048, 64          # 64 units per Carbon pixel
exec(open("carbon-map.py").read())                # defines C
NS = "{http://www.w3.org/2000/svg}"

def poly(*pts):
    p = pathops.Path(); pen = p.getPen(); pen.moveTo(pts[0])
    for q in pts[1:]: pen.lineTo(q)
    pen.closePath(); return p

def rect(x0, y0, x1, y1): return poly((x0, y0), (x1, y0), (x1, y1), (x0, y1))
def union(paths):
    r = pathops.Path()
    for p in paths: r = pathops.op(r, p, pathops.PathOp.UNION)
    return r
def minus(a, b): return pathops.op(a, b, pathops.PathOp.DIFFERENCE)

def elements(name):
    """Visible shapes of one SVG, each simplified with its own fill rule."""
    res = []
    for el in ET.parse(f"{src}/{name}.svg").getroot().iter():
        if el.tag not in (NS + "path", NS + "circle", NS + "rect"): continue
        style = (el.get("style") or "").replace(" ", "")
        if el.get("fill") == "none" or "fill:none" in style or el.get("opacity") == "0": continue
        t = Transform()                            # fontTools lacks rotate(a cx cy)
        for fn, args in re.findall(r"(\w+)\(([^)]*)\)", el.attrib.pop("transform", "")):
            v = [float(x) for x in re.split(r"[ ,]+", args.strip())]
            if fn == "translate": t = t.translate(*v)
            elif fn == "matrix": t = t.transform(v)
            elif fn == "rotate":
                cx, cy = v[1:] or (0, 0)
                t = t.translate(cx, cy).rotate(math.radians(v[0])).translate(-cx, -cy)
            else: raise ValueError(f"{name}: {fn}")
        root = ET.Element(NS + "svg"); root.append(el)
        p = pathops.Path(fillType=pathops.FillType.EVEN_ODD if "evenodd" in (el.get("fill-rule") or "") + style else pathops.FillType.WINDING)
        SVGPath.fromstring(ET.tostring(root)).draw(TransformPen(p.getPen(), t))
        p.simplify(fix_winding=True); res.append(p)
    return res

def box(x0, y0, x1, y1):                          # 2 px outline
    return minus(rect(x0, y0, x1, y1), rect(x0 + 2, y0 + 2, x1 - 2, y1 - 2))
def pill(x0, y0, x1, y1, r):
    p = pathops.Path()
    SVGPath.fromstring(f'<svg xmlns="{NS[1:-1]}"><rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" rx="{r}" ry="{r}"/></svg>').draw(p.getPen())
    return p
# Drawn here because Carbon has none; same grid, 2 px strokes.
OWN = {
    "ram": lambda: union([box(2, 8, 30, 22)] + [rect(x, 12, x + 4, 18) for x in (6, 14, 22)] + [rect(x, 22, x + 2, 26) for x in (5, 11, 19, 25)]),
    "mouse": lambda: union([minus(pill(8, 3, 24, 29, 8), pill(10, 5, 22, 27, 6)), rect(15, 9, 17, 14)]),
    "gaps": lambda: union([box(4, 5, 14, 27), box(18, 5, 28, 27)]),
    "nogaps": lambda: union([box(4, 5, 28, 27), rect(15, 5, 17, 27)]),
}

def variant(spec):
    name, _, mod = spec.partition("/")
    if name == "own": return OWN[mod]()
    if name.startswith("battery--") and name not in ("battery--charging",):
        # one body, fill width per level; Carbon's own levels differ in height
        level = {"battery--empty": 0, "battery--low": 2, "battery--quarter": 4, "battery--half": 8,
                 "battery--75": 11, "battery--full": 14}[name]
        body = elements("battery--half")[0]
        return union([body] + ([rect(8, 12, 8 + level, 20)] if level else []))
    els = elements(name)
    if name == "wifi":                             # contours kept, bottom (dot) first; ii draws the full icon faintly below
        els.sort(key=lambda p: -p.bounds[3])
        return union(els[: {"": 4}.get(mod) or int(mod)])
    p = union(els)
    if mod == "off":
        a, b = 3.4141, 28.5859
        p = minus(p, poly((2, b), (b, 2), (32, 5.4), (5.4, 32)))
        p = union([p, poly((2, b), (b, 2), (30, a), (a, 30))])
    if mod == "xoff":                              # other diagonal, for icons that lie along the first one
        a, b = 3.4141, 28.5859
        p = minus(p, poly((30, b), (4, 2), (0, 5.4), (26.6, 32)))
        p = union([p, poly((30, b), (a, 2), (2, a), (b, 30))])
    if mod == "dots":                              # bluetooth: connected
        p = union([p, rect(3, 15, 5, 17), rect(27, 15, 29, 17)])
    return p

specs = sorted(set(C.values()))
gname = {s: "c_%03d" % i for i, s in enumerate(specs)}
glyphs, metrics = {".notdef": TTGlyphPen(None).glyph()}, {".notdef": (UPM, 0)}
flip = Transform(U, 0, 0, -U, 0, UPM)              # em box = Carbon box, y up from 0
for s in specs:
    pen = TTGlyphPen(None)
    variant(s).draw(TransformPen(Cu2QuPen(pen, 1.0, reverse_direction=False), flip))
    glyphs[gname[s]] = pen.glyph()
chars = sorted({c for n in C for c in n})
cg = {c: "ch_%02x" % ord(c) for c in chars}
for c in chars: glyphs[cg[c]] = TTGlyphPen(None).glyph()

fb = FontBuilder(UPM, isTTF=True)
fb.setupGlyphOrder(list(glyphs)); fb.setupCharacterMap({ord(c): g for c, g in cg.items()})
fb.setupGlyf(glyphs)
tab = fb.font["glyf"]
for g in glyphs: metrics[g] = (0 if g.startswith("ch_") else UPM, getattr(tab[g], "xMin", 0) or 0)
fb.setupHorizontalMetrics(metrics)
fb.setupHorizontalHeader(ascent=UPM, descent=0)
fb.setupNameTable(dict(familyName=FAMILY, styleName="Regular", fullName=FAMILY, psName="LokCarbon-Regular",
    uniqueFontIdentifier="Lok Carbon (IBM Carbon based)", version="Version 1.000",
    copyright="Icons: Carbon Design System, (c) IBM, Apache-2.0"))
fb.setupOS2(sTypoAscender=UPM, sTypoDescender=0, sTypoLineGap=0, usWinAscent=UPM, usWinDescent=0)
fb.setupPost()
rules = "\n".join("  sub %s by %s;" % (" ".join(cg[c] for c in n), gname[C[n]]) for n in sorted(C, key=len, reverse=True))
addOpenTypeFeaturesFromString(fb.font, "languagesystem DFLT dflt;\nlanguagesystem latn dflt;\nfeature liga {\n%s\n} liga;\n" % rules)
fb.save(out)
print(f"{out}: {len(C)} names, {len(specs)} glyphs")
