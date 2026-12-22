"""Puts the symbols of two stats into one picture, for the mixed races.
Run it from the project folder after tools/bake_icons.gd: python3 tools/make_pair_icons.py"""
from PIL import Image

STATS = ["run", "climb", "swim", "fly"]
PATH = "assets/icons/stop_%s.png"
SIZE = 256


def small(stat):
    icon = Image.open(PATH % stat).convert("RGBA")
    return icon.crop(icon.getbbox()).resize((round(SIZE * 0.62), round(SIZE * 0.62 * icon.crop(icon.getbbox()).height / icon.crop(icon.getbbox()).width)), Image.LANCZOS)


for i, first in enumerate(STATS):
    for second in STATS[i + 1:]:
        both = Image.new("RGBA", (SIZE, SIZE))
        a, b = small(first), small(second)
        both.alpha_composite(a, (0, 0))
        both.alpha_composite(b, (SIZE - b.width, SIZE - b.height))
        both.save(PATH % (first + "+" + second))
