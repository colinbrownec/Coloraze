# Coloraze (Godot 4 rewrite)

This is a rewrite of the 2011–2012 Flash game Coloraze. The original FlashPunk/AS3 source is in
`../ColorazeTrackMill/`, and `ColorazeDistributable` is the reference build. You roll a wheel through
levels. Touching a toggle block changes your color, and most blocks only respond (or only become
passable) when you match their color. White objects work for every color.

## Running

```sh
godot --path .                     # play
godot -e --path .                  # open in the editor
godot --path . -- --level 14       # jump straight into level 15 (0-based index)
```

The project targets Godot 4.7 with the Compatibility renderer. It renders at 640×480 and scales
with nearest-neighbour filtering.

## Controls

| Key | Action |
|---|---|
| ← → (or A/D) | roll |
| ↑ / Z / Space / W | jump (hold to keep hopping; release early for a short hop) |
| R / Enter | restart the level |
| C | return to the last checkpoint |
| P | pause |
| Esc | back to level select |
| M | mute |

## Layout

| Path | What |
|---|---|
| `autoload/` | `Palette` (the 12 colors), `Save` (medals, best times, unlocks), `Audio`, `Game` (screen changes + the "squares" wipe) |
| `scripts/level_codec.gd` | the original 4-chars-per-block level string format |
| `scripts/level_screen.gd` | builds a level, runs the camera, checkpoints, finish and exit |
| `scripts/wheel.gd` | the player: physics, triggers, death |
| `scripts/blocks/` | one class per block type, all extending `Block` |
| `scripts/editor/` | level editor: screen, canvas, palette overlay, overview map, saved levels |
| `scripts/ui/`, `scripts/fx/` | menus, level select, finish screen, HUD, background effects |
| `data/levels.json` | the 90 campaign levels, extracted by `tools/extract_levels.py` |
| `data/demo_levels.json` | sample levels for the new blocks, built by `tools/make_demo_levels.py` |
| `assets/` | the original sprites (white, tinted at runtime), sounds, music and 04b03 font |

## Tests

```sh
godot --headless --path . -s tests/test_levels.gd                  # all 90 levels decode, round-trip, sane
godot --headless --path . --fixed-fps 60 -- --test test_mechanics  # block-behaviour scenarios
godot --headless --path . --fixed-fps 60 -- --test test_editor     # editor rules, undo, save/load, test-play
godot --headless --path . --fixed-fps 60 -- --test test_my_levels  # My Levels: play, best times, edit, demo seeding
godot --headless --path . --fixed-fps 60 -- --test test_demo_levels  # replays each demo level's solution to the finish
```

`test_demo_levels` takes `--only N`, `--trace` (wheel position every 15 frames) and, without `--headless`,
`--shots DIR` (a screenshot every 30 frames).

`-- --drive "wait:60,right:40,jump+right:20,key_Tab:3,click@300@200:3"` feeds scripted input
(durations in 60 fps frames; `key_<Name>` sends a raw key, `click@x@y` clicks at viewport pixels). Combine it
with `--write-movie out.png --fixed-fps 60` to record a run.

## Differences from the original

- **Physics** uses `CharacterBody2D` at 60 Hz instead of the original 1px-step collision at 45 fps.
  The constants are converted exactly (see the top of `wheel.gd`), and the quirks are kept: gravity
  that ramps up in the air, the jump-cut, stopping instantly when you let go, and gel bounces scaled
  by fall height. The 3px automatic step-up is gone because the circle collider handles edges.
- **Medal times** are still the original values. The feel is close but not identical, so some may
  need retuning. Best times are now saved per level, which gives data for that.
- **Portals** warp within 20px of their center (the original used 10px, which felt too tight with
  smooth movement). Tune `PortalBlock.WARP_RADIUS`.
- **Checkpoints** snapshot every block's state generically. A crumbling block that was mid-fall is
  restored as already gone.
- **Dropped:** Mochi ads, Kongregate, the TrackMill login/upload flow, and the "More Games" and
  "Player Levels" links.
- **Level data quirks kept:** level 86 has blocks at y = 62 (just past the editor's grid), and
  level 72 has an unpaired portal that does nothing, as before.

## New blocks

Six blocks that weren't in the original (type ids 18–23, so level codes that use them won't load in
the Flash game). Like the rest, each one only reacts when the wheel matches its color, or always if
it's white.

| Block | Effect |
|---|---|
| **Ice** | Solid and slippery: letting go doesn't stop you, and turning around takes a while. Kicks up ice chips. |
| **Bumper** | Fires the wheel straight away from its center, harder than a jump. Unmatched, it's a plain block. |
| **Dash** | Rolling over it launches you at about twice top speed. The extra speed bleeds off over a second, leaving an afterimage trail. |
| **Float** | Not solid. An updraft that lifts the wheel while it's inside, so stacked columns become elevators you can steer in. |
| **Swap** | Trades colors with the wheel: you take the block's color and it keeps yours. Once per touch. |
| **Flip** | Switches between solid and ghost every time a matching wheel jumps. A block that turns solid while you're inside it waits until you're clear. |

The sprites are generated in the original style by `tools/make_block_art.gd`. To change them, edit that
script and run it with `godot --headless --path . -s tools/make_block_art.gd`, then `godot --headless --path . --import`.
The title logo (`assets/sprites/logo_fx.png`) is baked the same way from the original `logo.png` by
`tools/make_logo.gd`.

Six demo levels, one per block (Thin Ice, Pinball, Bolt Run, Updraft, Swap Shop, Flip Flop), are
copied into My Levels the first time the game runs. Hovering one shows what it demonstrates. A demo
you delete stays deleted (`save.cfg` remembers which demos were added). They're ASCII maps in
`tools/make_demo_levels.py`. Each has a scripted solution that `test_demo_levels` replays, so rerun
that test after editing a map.

## Level credits

Levels by the TrackMill community: Pemdas13 (13), adjsart (11), TheBubbleMan (5),
BlueMockingBird (3), mla96 (3), Phant0m (2), Deezy1337 (2), failoer, splatymatty, automaker48,
16inch hero, 148bsaa, Chaos, Kaden66, HailReeses and &lt;spi&gt;. All other levels are by Colin Brown.

## Level editor

Choose **Make** on the title screen (or run `godot --path . -- --editor`). It's a port of the
original TrackMill editor: a 62×62 grid drawn at half scale.

| Input | Action |
|---|---|
| left click / drag | paint the current block |
| right click / drag, or Ctrl/D + click | erase |
| Alt + click | pick up the block under the cursor |
| hold Space or F (Tab pins it) | block & color palette, plus New / Save / Save As / Load / Delete / Import / Share / Test |
| arrow keys, mouse at screen edge, middle-drag | pan |
| mouse wheel, + / - | zoom |
| Z | overview of the whole level; arrow keys there shift every block (wrapping) |
| T | test-play; X drops a test checkpoint, C returns to it, Esc comes back |
| S / Ctrl+Shift+S, L | save / save as, load |
| Ctrl+Z, Ctrl+Y (Ctrl+Shift+Z) | undo, redo |
| Esc | back to the title screen (your work in progress is kept) |

Rules carried over from the original: one wheel per level (placing another moves it), and at most
two portals per color. Levels are saved in `user://custom_levels.json`. The work in progress
survives test runs and restarts via `user://editor_session.json`. **Share** shows the level code
(the same 4-chars-per-block format as the campaign), and **Import** loads one. That means codes
from the original game work too.

**My Levels** (button on level select) lists your saved levels with previews. Click a box to play
it, or hover and choose "edit". Finishing shows your time and best (no medals). Best times reset when
you change the level's layout. "+ New Level" opens a fresh editor. This replaces the original's
online "Player Levels" page.

New compared to the original: undo/redo, zoom, eyedropper, click-to-jump in the overview, and a
save-changes prompt.
