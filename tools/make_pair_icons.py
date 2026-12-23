"""Puts the symbols of two to four stats into one picture, for the mixed races.
Run it from the project folder after tools/bake_icons.gd: python3 tools/make_pair_icons.py"""
from PIL import Image

STATS = ["run", "climb", "swim", "fly"]
PATH = "assets/icons/stop_%s.png"
SIZE = 256


def small(stat, part=0.62):
    icon = Image.open(PATH % stat).convert("RGBA")
    return icon.crop(icon.getbbox()).resize((round(SIZE * part), round(SIZE * part * icon.crop(icon.getbbox()).height / icon.crop(icon.getbbox()).width)), Image.LANCZOS)


for i, first in enumerate(STATS):
    for second in STATS[i + 1:]:
        both = Image.new("RGBA", (SIZE, SIZE))
        a, b = small(first), small(second)
        both.alpha_composite(a, (0, 0))
        both.alpha_composite(b, (SIZE - b.width, SIZE - b.height))
        both.save(PATH % (first + "+" + second))

for left_out in reversed(STATS):
    three = [stat for stat in STATS if stat != left_out]
    all_three = Image.new("RGBA", (SIZE, SIZE))
    a, b, c = (small(stat, 0.52) for stat in three)
    all_three.alpha_composite(b, ((SIZE - b.width) // 2, 0))
    all_three.alpha_composite(a, (0, SIZE - a.height))
    all_three.alpha_composite(c, (SIZE - c.width, SIZE - c.height))
    all_three.save(PATH % "+".join(three))

four = Image.new("RGBA", (SIZE, SIZE))
for i, stat in enumerate(STATS):
    icon = small(stat, 0.48)
    cell = SIZE // 2
    four.alpha_composite(icon, (i % 2 * cell + (cell - icon.width) // 2, i // 2 * cell + (cell - icon.height) // 2))
four.save(PATH % "+".join(STATS))
