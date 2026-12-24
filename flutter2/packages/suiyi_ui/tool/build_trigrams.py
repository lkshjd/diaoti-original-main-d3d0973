"""Rebuild the original trigram and notation fallback. Requires fontTools only for regeneration."""
from pathlib import Path
from math import sin, cos, tau

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

font = FontBuilder(1000, isTTF=True)
names = {u: f'uni{u:04X}' for u in range(0x2630, 0x2638)}
names.update({ord(ch): f"uni{ord(ch):04X}" for ch in "⊕≥～"})
font.setupGlyphOrder(['.notdef', *names.values()])
font.setupCharacterMap(names)
glyphs = {'.notdef': TTGlyphPen(None).glyph()}
for code, name in names.items():
    pen = TTGlyphPen(None)
    if code == ord('⊕'):
        for radius, direction in [(385, -1), (318, 1)]:
            for i in range(64):
                angle = direction * tau * i / 64
                point = (round(500 + radius * cos(angle)), round(395 + radius * sin(angle)))
                (pen.moveTo if i == 0 else pen.lineTo)(point)
            pen.closePath()
        pen.moveTo((465, 640))
        for point in [(535, 640), (535, 430), (745, 430), (745, 360), (535, 360),
                      (535, 150), (465, 150), (465, 360), (255, 360), (255, 430), (465, 430)]:
            pen.lineTo(point)
        pen.closePath()
        glyphs[name] = pen.glyph()
        continue
    if code == ord('≥'):
        pen.moveTo((140, 785))
        for point in [(860, 510), (860, 435), (140, 160), (140, 242), (765, 473), (140, 703)]:
            pen.lineTo(point)
        pen.closePath()
        pen.moveTo((140, 115))
        pen.lineTo((860, 115))
        pen.lineTo((860, 45))
        pen.lineTo((140, 45))
        pen.closePath()
        glyphs[name] = pen.glyph()
        continue
    if code == ord('～'):
        points = [(100 + 20 * i, 395 + round(100 * sin(tau * i / 40))) for i in range(41)]
        pen.moveTo((100, 430))
        for x, y in points[1:]:
            pen.lineTo((x, y + 35))
        for x, y in reversed(points):
            pen.lineTo((x, y - 35))
        pen.closePath()
        glyphs[name] = pen.glyph()
        continue
    # In Unicode order bit 0 breaks the top line, bit 2 the bottom line.
    for row in range(3):
        y = 590 - row * 245
        spans = [(100, 430), (570, 900)] if (code - 0x2630) & (1 << row) else [(100, 900)]
        for left, right in spans:
            pen.moveTo((left, y))
            pen.lineTo((left, y + 130))
            pen.lineTo((right, y + 130))
            pen.lineTo((right, y))
            pen.closePath()
    glyphs[name] = pen.glyph()
font.setupGlyf(glyphs)
font.setupHorizontalMetrics({g: (1000, 100 if g != '.notdef' else 0) for g in glyphs})
font.setupHorizontalHeader(ascent=900, descent=-200)
font.setupNameTable(dict(familyName='Suiyi Trigrams', styleName='Regular',
                         fullName='Suiyi Trigrams Regular', psName='SuiyiTrigrams-Regular'))
font.setupOS2(sTypoAscender=900, sTypoDescender=-200, usWinAscent=900, usWinDescent=200)
font.setupPost()
font.font['head'].created = font.font['head'].modified = 3800000000
font.font.recalcTimestamp = False
font.save(Path(__file__).resolve().parents[1] / 'assets/fonts/SuiyiTrigrams.ttf')
