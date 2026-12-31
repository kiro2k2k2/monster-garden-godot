"""Makes assets/fonts/MPlusRoundedJapanese.ttf, the Japanese letters of the game.

The full font has 3.5 MB. This keeps only the characters that the game uses, all kana,
and the 2965 most common kanji (JIS level 1), so that players can give Japanese names.
Run it again when a check in tests/smoke_test.gd says that a character is missing:

    pip install fonttools
    python3 tools/make_japanese_font.py MPLUSRounded1c-Bold.ttf

The full font: https://github.com/google/fonts/tree/main/ofl/mplusrounded1c
"""
import pathlib, sys

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
FONTS = ROOT / "assets" / "fonts"

used = {c for file in [*ROOT.glob("data/*.json"), *ROOT.glob("scripts/*.gd")] for c in file.read_text(encoding="utf-8")}
kana = {chr(c) for c in range(0x3000, 0x3100)}
signs = {chr(c) for c in range(0xFF01, 0xFF5F)}
kanji = {bytes([0xA0 + row, 0xA0 + cell]).decode("euc_jp", "ignore") for row in range(16, 48) for cell in range(1, 95)}

latin = set(TTFont(FONTS / "Fredoka.ttf").getBestCmap())  # Fredoka draws these
wanted = {ord(c) for c in used | kana | signs | kanji if c} - latin

font = TTFont(sys.argv[1])
options = subset.Options()
options.layout_features = []
options.hinting = False
options.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14]
cutter = subset.Subsetter(options)
cutter.populate(unicodes=wanted)
cutter.subset(font)

# The same line height as Fredoka, or every Japanese text would be a quarter higher.
like = TTFont(FONTS / "Fredoka.ttf")
scale = font["head"].unitsPerEm / like["head"].unitsPerEm
up, down = round(like["hhea"].ascent * scale), round(like["hhea"].descent * scale)
font["hhea"].ascent, font["hhea"].descent, font["hhea"].lineGap = up, down, 0
font["OS/2"].sTypoAscender, font["OS/2"].sTypoDescender, font["OS/2"].sTypoLineGap = up, down, 0
font["OS/2"].usWinAscent, font["OS/2"].usWinDescent = up, -down

out = FONTS / "MPlusRoundedJapanese.ttf"
font.save(out)
print(f"{out} ({out.stat().st_size / 1e6:.2f} MB, {len(font.getBestCmap())} characters)")
