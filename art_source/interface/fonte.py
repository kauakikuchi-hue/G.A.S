"""As letras do jogo, a partir da Inter (Rasmus Andersson, SIL OFL 1.1) que vem com o Blender.

A referência é o número branco pesado pintado nos capacetes e a plaquinha GAS do peito: uma
grotesca preta e estreita para títulos, números e botões, e uma mais leve para frases.
Gera ui/style/gas_heavy.ttf, ui/style/gas_text.ttf e a licença.

    python art_source/interface/fonte.py

Precisa de fontTools. Sem o pacote brotli, abre o arquivo com o Node.
"""

import os
import subprocess
import sys
import types

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "ui", "style")
BLENDER = "C:/Program Files/Blender Foundation/Blender 5.2"
SOURCE = BLENDER + "/5.2/datafiles/fonts/Inter.woff2"
LICENSE = BLENDER + "/license/spdx/OFL-1.1.txt"

try:
    import brotli  # noqa: F401
except ImportError:
    NODE = (
        "const z=require('zlib');const c=[];process.stdin.on('data',d=>c.push(d));"
        "process.stdin.on('end',()=>process.stdout.write(z.brotliDecompressSync(Buffer.concat(c))))"
    )

    class Decompressor:
        done = False

        def process(self, data, output_buffer_limit=None):
            self.done = True
            return subprocess.run(["node", "-e", NODE], input=data, stdout=subprocess.PIPE, check=True).stdout

        def is_finished(self):
            return self.done

    fake = types.ModuleType("brotli")
    fake.Decompressor, fake.error = Decompressor, OSError
    sys.modules["brotli"] = fake

from fontTools import subset  # noqa: E402
from fontTools.pens.transformPen import TransformPen  # noqa: E402
from fontTools.pens.ttGlyphPen import TTGlyphPen  # noqa: E402
from fontTools.ttLib import TTFont  # noqa: E402
from fontTools.varLib.instancer import instantiateVariableFont  # noqa: E402

# Latim com acentos, pontuação e os símbolos que as telas usam.
LETTERS = [*range(0x20, 0x7F), *range(0xA0, 0x180), 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022,
           0x2026, 0x20AC, 0x2190, 0x2191, 0x2192, 0x2193, 0x25A0, 0x25B2, 0x25BC, 0x25CB, 0x25CF, 0x00D7, 0x2212]


def make(name, file, weight, size, wide, space):
    """`wide`: largura das letras; `space`: folga somada a cada letra, em milésimos do corpo."""
    font = instantiateVariableFont(TTFont(SOURCE), {"wght": weight, "opsz": size})
    options = subset.Options()
    options.layout_features = ["kern", "mark", "mkmk", "ccmp", "locl", "tnum", "case"]
    options.name_IDs = ["*"]
    options.notdef_outline = True
    picker = subset.Subsetter(options)
    picker.populate(unicodes=LETTERS)
    picker.subset(font)
    glyphs, metrics = font.getGlyphSet(), font["hmtx"].metrics
    extra = round(space * font["head"].unitsPerEm / 1000)
    # Bolinhas e setas não se espremem.
    marks = {font.getBestCmap()[code] for code in LETTERS if code >= 0x2190 and code != 0x2212}
    drawn = {}
    for glyph in font.getGlyphOrder():
        pinch = 1.0 if glyph in marks else wide
        pen = TTGlyphPen(None)
        # Compostos viram contorno, para a folga não separar o acento da letra.
        from fontTools.pens.recordingPen import DecomposingRecordingPen
        flat = DecomposingRecordingPen(glyphs)
        glyphs[glyph].draw(flat)
        flat.replay(TransformPen(pen, (pinch, 0, 0, 1, extra / 2, 0)))
        drawn[glyph] = pen.glyph()
    for glyph, shape in drawn.items():
        font["glyf"][glyph] = shape
        shape.recalcBounds(font["glyf"])
        width = metrics[glyph][0]
        pinch = 1.0 if glyph in marks else wide
        metrics[glyph] = (round(width * pinch) + (extra if width else 0), getattr(shape, "xMin", 0))
    squeeze_kerning(font, wide)
    for record in list(font["name"].names):
        text = {1: name, 2: "Regular", 3: name + " 1.0", 4: name, 6: name.replace(" ", ""), 16: name, 17: "Regular"}
        if record.nameID in text:
            record.string = text[record.nameID]
        elif record.nameID in (5, 7, 8, 9, 10, 11, 12, 25):
            font["name"].names.remove(record)
    font["name"].setName("Baseada na Inter, de The Inter Project Authors", 10, 3, 1, 0x409)
    for table in ("STAT", "avar", "MVAR", "HVAR", "gvar", "fvar", "cvar"):
        if table in font:
            del font[table]
    font["OS/2"].usWeightClass = weight
    font.flavor = None
    font.save(os.path.join(OUT, file))
    print("FONTE", file, len(font.getGlyphOrder()), os.path.getsize(os.path.join(OUT, file)))


def squeeze_kerning(font, wide):
    """Letras mais estreitas pedem ajustes de par menores na mesma medida."""
    if "GPOS" not in font:
        return
    seen = set()

    def walk(item):
        if id(item) in seen or isinstance(item, (str, int, float, bytes, type(None))):
            return
        seen.add(id(item))
        if type(item).__name__ == "ValueRecord":
            for key in ("XAdvance", "XPlacement"):
                if getattr(item, key, None):
                    setattr(item, key, round(getattr(item, key) * wide))
            return
        if type(item).__name__ == "Anchor":
            item.XCoordinate = round(item.XCoordinate * wide)
            return
        for child in item if isinstance(item, (list, tuple)) else item.values() if isinstance(item, dict) else vars(item).values():
            walk(child)

    walk(font["GPOS"].table)


os.makedirs(OUT, exist_ok=True)
make("GAS Grotesk Heavy", "gas_heavy.ttf", 900, 32, 0.84, 6)
make("GAS Grotesk Text", "gas_text.ttf", 680, 20, 0.90, 4)
text = open(LICENSE, encoding="utf-8").read()
open(os.path.join(OUT, "OFL.txt"), "w", encoding="utf-8", newline="\n").write(
    "Copyright 2016 The Inter Project Authors (https://github.com/rsms/inter)\n"
    "GAS Grotesk é uma versão modificada da Inter, sob a mesma licença.\n\n" + text)
