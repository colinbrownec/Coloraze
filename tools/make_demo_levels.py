#!/usr/bin/env python3
"""Builds data/demo_levels.json: small player levels that show off the six newer blocks.

Each level is an ASCII map (row 0 at the top, one char per 40px cell) plus a scripted
`solution` in the --drive format, which tests/test_demo_levels.gd replays to prove the level
can be finished. The game copies these into My Levels on first run (see CustomLevels.seed_demos).

    python3 tools/make_demo_levels.py
"""
import json
import pathlib

# type ids (scripts/level_codec.gd)
WHEEL, FINISH, BLOCK, COLOCK, TOGGLE, INVISIBLE, BROKEN, BOOST, PORTAL, KEY, LOCK, SPIKE, GEL, \
    GRAV, SPAWN, PLATFORM, CHECKPOINT, COLLECTABLE, ICE, BUMPER, DASH, FLOAT, SWAP, FLIP = range(24)
# color ids (autoload/palette.gd)
RED, ORANGE, YELLOW, GREEN, BLUE, PURPLE, WHITE, BROWN, PALE, LIME, CYAN, PINK = range(12)

COMMON = {
    "W": (WHEEL, WHITE), "F": (FINISH, WHITE), "#": (BLOCK, WHITE), "^": (SPIKE, WHITE),
    "*": (COLLECTABLE, WHITE), "C": (CHECKPOINT, WHITE),
}

LEVELS = [
    {
        "name": "Thin Ice",
        "about": "Ice keeps you sliding. Blue ice grips until you turn blue, then brake to stop under the finish.",
        "legend": {"~": (ICE, WHITE), "b": (ICE, BLUE), "B": (TOGGLE, BLUE), "=": (BLOCK, CYAN)},
        "map": """
..................................................
....................................========F=====
..............*...................................
.W......^....~~.........^..........B............^=
===~~~~~~~~~~==^^^~~~~~~~~~~~bbbbbbbbbbbbbbbbbbbbb=
""",
        "solution": "wait:20,right:@x>5.6,jump+right:24,right:@x>11.2,jump+right:@x>18.5,right:@x>21.8,"
                    "jump+right:24,right:@x>42.6,left:37,jump:30",
    },
    {
        "name": "Pinball",
        "about": "Bumpers fling you away from their center, higher than any jump. Pink ones wait until you're pink.",
        "legend": {"o": (BUMPER, WHITE), "p": (BUMPER, PINK), "P": (TOGGLE, PINK), "=": (BLOCK, PINK)},
        "map": """
.........................................
.......................................F.
.....................................====
.....................................====
.............................P.......====
.............=====^^o^^^============p====
.............=====.......................
.W...........=====.......................
============o=====.......................
.........................................
""",
        "solution": "wait:20,right:@x>16.5,jump+right:24,right:@x>41",
    },
    {
        "name": "Bolt Run",
        "about": "Dash pads launch you at double speed over gaps you can't jump. Yellow pads need you yellow.",
        "legend": {">": (DASH, WHITE), "y": (DASH, YELLOW), "Y": (TOGGLE, YELLOW), "=": (BLOCK, YELLOW)},
        "map": """
.................................
.................................
.W.............Y...............F.
====>>>.....=====yyy.....========
.......^^^^^........^^^^^........
""",
        "solution": "wait:20,right:@x>6.4,jump+right:24,right:@x>19.4,jump+right:24,right:@x>33",
    },
    {
        "name": "Updraft",
        "about": "Float zones lift you; steer around the spikes as you rise. Green ones need you green.",
        "legend": {"o": (FLOAT, WHITE), "g": (FLOAT, GREEN), "G": (TOGGLE, GREEN), "=": (BLOCK, GREEN)},
        "map": """
............ggg...F..
............ggg=====.
............ggg=.....
............ggg=.....
............ggg=.....
..=ooo..G...ggg=.....
..=ooo==========.....
..=ooo=..............
..=o^^=..............
..=ooo=..............
..=ooo=..............
..=ooo=..............
..=^^o=..............
..=ooo=..............
..=ooo=..............
..=ooo=..............
.W.ooo=..............
=======..............
""",
        "solution": "wait:20,right:@x>5.4,wait:@y<11.4,left:@x<3.6,wait:@y<5.2,right:@x>13.4,wait:@y<0.2,right:@x>18",
    },
    {
        "name": "Swap Shop",
        "about": "Swap blocks trade colors with you. Watch them change as you pass.",
        "legend": {"a": (SWAP, BLUE), "c": (COLOCK, BLUE), "s": (SWAP, GREEN), "k": (COLOCK, GREEN),
                   "t": (SWAP, PURPLE), "u": (COLOCK, PURPLE), "R": (WHEEL, RED), "f": (FINISH, PURPLE),
                   "=": (BLOCK, PURPLE)},
        "map": """
==========================
.........c.....k......u...
.........c.....k......u...
.R...a...c..s..k...t..u..f
==========================
""",
        "solution": "wait:20,right:400",
    },
    {
        "name": "Flip Flop",
        "about": "Every jump flips flip blocks between solid and ghost. Count your jumps.",
        "legend": {"x": (FLIP, WHITE), "=": (BLOCK, ORANGE)},
        "map": """
...............................
.......x...............x.......
.W.....x...#...........x......F
====xxx=======xxxxxxxxx========
....^^^.......^^^^^^^^^........
""",
        "solution": "wait:20,right:@x>6.2,jump+right:24,right:@x>9.8,jump+right:24,right:@x>20.6,jump+right:24,right:@x>30",
    },
]


def encode_char(n: int) -> str:
    if n >= 36:
        return chr(n + 61)
    if n >= 10:
        return chr(n + 55)
    return chr(n + 48)


def build(level: dict) -> str:
    legend = dict(COMMON, **level["legend"])
    rows = level["map"].strip("\n").split("\n")
    blocks = []
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in ". ":
                continue
            t, c = legend[ch]
            blocks.append((t != WHEEL, y, x, t, c))
    blocks.sort()
    wheels = [b for b in blocks if b[3] == WHEEL]
    assert len(wheels) == 1, f"{level['name']}: needs exactly one wheel"
    return "".join(chr(65 + t) + chr(65 + c) + encode_char(x) + encode_char(y) for _, y, x, t, c in blocks)


def main() -> None:
    out = [{"name": lv["name"], "about": lv["about"], "data": build(lv), "solution": lv["solution"]}
           for lv in LEVELS]
    path = pathlib.Path(__file__).resolve().parent.parent / "data" / "demo_levels.json"
    path.write_text(json.dumps(out, indent="\t") + "\n")
    print(f"wrote {len(out)} levels to {path}")


if __name__ == "__main__":
    main()
