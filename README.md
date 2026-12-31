# Monster Garden (Godot version)

A cute 3D monster garden for Windows and the browser. "Monster Garden" and all names in the game are placeholders for now.

Current state: **Phase 4j, Japanese as third language, rivals get half of your bonuses, shorter races that grow from world to world, staffs and Rock Orbs in four colors, readable relic descriptions on the map, a first egg and an easy first race for new players, a start boost, achievements, a little dragon with a shop, four worlds, the ending, the mystery chest with shards, a free camera, and it fits on phones.** Hatch eggs, raise up to 6 monsters with fruit, DNA and eggs, change their colour and name, and buy things in the shop. Every monster gets its own look and name from a seed. Soul Link gives them parts of animals (15 animals, in the colour of the monster, and 6 hidden ones). The game saves by itself.

## Play it

https://kiro2k2k2.github.io/monster-garden-godot/ (saves stay in your own browser)

## Open it

1. Get Godot 4.8 (standard version, not .NET).
2. In the Godot start window click **Import** and choose `project.godot`.
3. Press **F5** to play.

## Controls

| Input | What it does |
|---|---|
| Drag with the mouse | Rotate the camera |
| Mouse wheel | Zoom |
| Camera button, bottom left | Free camera in the garden and on the world map: W A S D or the arrow keys fly where you look, Q / E down and up, Shift faster, dragging looks around, the wheel moves forward and back. Press it again to return to your monster. Without it the camera stays there |
| Space | Follow the selected monster, on and off |
| Double-click | Reset the camera |
| Click a monster | It does a trick |
| Click a name in the monster list | This monster comes to the middle |
| F | Feed the first fruit you have |
| Eye button above the camera button, or H | Hide or show all menus, in the garden and on the world map. The eye stays, a bit see-through |
| Esc | Close a window |

### On a phone

Hold it sideways. The first tap fills the screen (Options has a button for it).

| Finger | What it does |
|---|---|
| Drag | Rotate the camera |
| Two fingers | Zoom |
| Double-tap | Reset the camera |
| Camera button | Free camera with a joystick at the left and arrows for up and down at the right. Another finger looks around |
| Small arrows in the panels | Close and open the monster list, the stats, the relics. The list and the stats are open from the start and only an arrow keeps them closed. The tutorial may close them for a moment (`prepare_spot()`, `restore_panels()`) |
| Tap the open tab (Eggs, Fruit, DNA) again | Hide the cards |
| Race: NITRO at the left, DASH at the right | Hold and tap at the same time, a third finger turns the camera |

`phone.gd` decides if the phone menus are used (touch screen, less than 600 CSS pixels on the short side), scales the menus and lowers the 3D resolution. A text whose key ends in `_touch` replaces the normal one on touch screens. To try the phone menus on a PC: `godot --resolution 915x412 -- phone`.

The pirate chest beside the monster is the mystery chest. For 250 coins it always holds 2 random brushes and one part of a rare hidden soul, and each with its own chance also an epic (27 %) and a legendary part (7 %). A part of an animal that is already complete becomes shards (3, 5 or 8). In Soul Link, shards unlock missing parts one by one (10, 15 or 25 for each part). Brushes are only found there, not in the shop. The first won race of a player makes it free once: the garden congratulates and a hand points at the chest (`free_chest` in the settings of the save). Every worn hidden part gives 1% of the monster's own value to Run, Climb, Swim and Fly (`percent_per_part`). Price and chances are under `mystery_chest` in `data/rules.json`, the shard numbers under `shards`.

The **World Map** button opens Noob Island: pick a path of 8 stops, win DNA and find relics. Point at a relic in the panel at the left, or tap it, to read what it does. At a resting spot the monster sleeps for 1 heart, then the little dragon opens its shop: it swaps up to 4 relics for random others of the same rarity, each once per visit, and sells one secret relic for 50 coins (`shop` in `data/rules.json`, `dragon_kid.gd`). A race has 6 parts of 30 m on Noob Island, 7 on Volcano Island, 8 on Canyon Island and 9 on Moon Island (`track` in `data/worlds.json`). Boss and Special Boss always have 8 (`map` in `data/rules.json`). Races are real: hold **Shift** for nitro and tap **Space** for dash (both keys can be changed before the start). Everybody starts side by side on the start line, and the relics of this run are shown at the right: point at one, or tap it, to read what it does. Every rival has 3 seconds of nitro. Whoever falls 10% of the track behind you gets free nitro until 5%, on Moon Island from 20% until 10% (`chase` in `data/rules.json` and `data/worlds.json`). The rivals of every race are made right before it from the permanent stats of the monster (`RaceSim.reference_dna`): 60% the average of the four stats and 40% the stats this track needs, where one stat counts only up to 1.5 times the average of the other three, minus up to 15% for strong monsters, but at least the `least_dna` of the world. The result is multiplied with the numbers of the world and the race (`boss_strength` in `data/worlds.json` replaces the one of a boss difficulty). In every skill the rivals also get half of what relics, worn hidden parts and the alignment add to the monster in it (`bonus_share` in `data/rules.json`). A run belongs to the monster that started it until it ends (`MapRun.racers`): with another one selected, World Map asks if you want to switch back or start a new run from Noob Island. Relics for a stat give a fixed amount or a percentage of the monster's own stat, whichever is higher (`effect` and `percent` in `data/relics.json`). Beat the boss in place 1 to 3 to open the portal. The small island with the purple star swims along beside you. It is the Special Boss: one try per map, only 1st place wins.

Behind the portal lies **Volcano Island**: every race needs two skills, the rivals are stronger, and its boss gives the Fire Orb. The next portal leads to **Canyon Island**: three skills in every race, even stronger rivals, and the Rock Orb (+10 in one stat). Its portal leads to **Moon Island**, the last world: all four skills in every race, the strongest rivals, and the Moon Orb (+10 Run, Climb, Swim and Fly). After its boss the red dragon flies your monster home to the garden, and the World Map starts again at Noob Island. **Test > Watch the ending** shows this at any time. **Restart world** always starts a fresh run on Noob Island.

The Monkey King Staff (+5) and the Rock Orb (+10) come in four colors, one for each stat, and the boss gives one of them by chance. In `data/treasures.json` such a treasure has `one_stat` instead of `stats`. `rules.gd` makes the four entries from it (`monkeystaff_run` and so on), each needs its own picture. Saves from before had only one color (`old_stat`), it is changed when the save is loaded. The Codex shows the original picture with four color dots.

The garden island always stays the same, but the sky, the sea and the horizon around it follow the island of your map: lava and a smoking volcano, canyons at sunset, or a sea of stars with the Earth in the sky.

Food can be given every second, even while the monster still eats.

The **Test** button gives coins, eggs and DNA, and can unlock all islands (choose one with **World Map**, then **Restart world**, which only offers the islands while the cheats are on). It is hidden until the testing cheats are turned on in **Options**, which needs a password. They are off again at every start. `cheat_lock` in `data/rules.json` only holds a salted hash of the password.

The countdown fills a yellow bar (`start_meter.gd`). Dash in its red top, the last second, is a perfect start: a dash of 30 % right at GO. In the second before it is a normal dash, and earlier nothing happens. The numbers are `start` in the `race` part of `data/rules.json`.

The trophy at the bottom right opens the **Achievements** (`data/achievements.json`, rewards per level in `data/rules.json`). A finished one gets a golden border, press it to take the coins. `counts` names the number in `Game.progress` that belongs to it.

## Saves

A new player starts with one egg in the middle and no menus. Two clicks open it (`first_egg.gd`, words and hand in `egg_hint.gd`), then the first race starts: one part of every discipline against one very weak rival (`first` in the `race` part of `data/rules.json`). It can be repeated until it is won, the prize is a part of a rare hidden soul, and the tutorial follows. `first_race` in the save is true until it is won. `first_egg` in the save is true until then. Saves without it are older and never get the egg. "Delete all data" starts with an egg too.

Progress is saved after every change in `garden_save.json`, with a backup next to it. On Windows it is in `%APPDATA%\monster_garden`. The browser build keeps its save in the browser, so each browser has its own garden. Delete the save to start over. The limit of 6 monsters is `max_monsters` in `data/rules.json`; a garden that already has more keeps them, but gets no new one until there is room.

## Where things are

| Folder | Content |
|---|---|
| `data/` | Rules, fruits, brushes, animals, songs and texts (English, German and Japanese). Change balance numbers here. |
| `scenes/` | `main.tscn` is the garden, `monster.tscn` one monster, `hud.tscn` the menus |
| `scripts/` | Game code. `game.gd` holds and saves the progress, `rules.gd` answers rule questions, `garden.gd` connects the scene. `world_map.gd` does the same for the map: `map_run.gd` holds the random paths, `map_land.gd` builds the island from them. `free_flight.gd` is the free camera of both, `soft_cloud.gd` a cloud of the flying parts. |
| `shaders/` | Cartoon shading, outlines, ground, water and sky |
| `tests/` | Quick automatic check. `browser_values.json` has results from the browser game to compare with |
| `tools/` | Music and sound makers, item pictures and the one-file browser build |

The island and the monster are built by code (`island.gd`, `monster_builder.gd`). `garden_view.gd` builds what is far away around the garden, its sky and sea colours are in `land_theme.gd` (`GARDEN_SKIES`, `GARDEN_SEAS`). `monster_look.gd` decides the looks from the seed. `animal_parts.gd` builds the Soul Link parts with the shapes from `animal_painter.gd`: a new animal needs an entry in `data/animals.json`, one case per part, and a picture `dna_<id>.png`. Real `.glb` models replace the monster in Phase 5.

`hud.gd` builds the menus, `codex.gd` the Codex pages and `tutorial.gd` the pointing hand. To add a tutorial step, add an entry to `STEPS`, two texts, and the place in `Hud.spot()`.

## Languages

The game has English, German and Japanese (`LANGUAGES` in `rules.gd`). Every text in `data/` needs all of them, `smoke_test.gd` checks that, and also that the fonts have every letter. Fredoka has no Japanese letters, so `MPlusRoundedJapanese.ttf` helps out. It holds only a part of the full font: if the check misses a letter, run `tools/make_japanese_font.py` again. Japanese has no spaces, so `Rules.with_breaks()` marks where a line may break. Write Japanese texts without any marks.

For another language: add it to `LANGUAGES`, to every text in `data/`, a flag in `flag.gd`, and if needed its place names ("1st") in `Menu.place_name()`.

## Test and build

```
godot --headless --import
godot --headless --fixed-fps 20 -s tests/smoke_test.gd
godot --headless --fixed-fps 20 --resolution 915x412 -s tests/phone_test.gd -- phone
godot --headless --fixed-fps 20 --resolution 915x412 -s tests/phone_test.gd -- phone language=ja
mkdir -p build/web
godot --headless --export-release Web
python3 tools/make_single_html.py
```

The last step creates `build/MonsterGarden.html`, which opens with a double-click, and `build/site/`, the same game as separate files for a web page.

The public page is the branch `gh-pages`. To update it, copy the files of `build/site/` over the ones there and push. Keep `.nojekyll` and `licences.txt`. It shares its browser storage with the first Monster Garden at `/racer-monsters/`, so only use storage keys that start with `monster-garden-godot/`, and never clear the whole storage.

After changing `item_models.gd`, make the item pictures again. This one needs a screen, so no `--headless`:

```
godot --resolution 300x300 -s tools/bake_icons.gd
godot --resolution 300x300 -s tools/bake_icons.gd -- hand crown   # only these
```

## Rules

- The older browser game is the rulebook for rules, numbers and texts. No code or save data is shared, and work here never changes it.
- Graphics mode stays on Compatibility, and web exports stay single-threaded.
