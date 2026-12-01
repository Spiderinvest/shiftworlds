# SHIFTWORLDS

**One button flips the world.**

A 2D platformer made for **GitHub Game Off 2026** — theme: **SHIFT**.

One press swaps Overworld, Underworld and Void — and the floor you were
standing on might not exist anymore. Your shift meter drains in the
Underworld and Void; run out and you're yanked back. Shift into solid
ground and it's a phase crash.

- 15 levels, solver-verified winnable
- Lantern Shards, missions, Bronze → Platinum ranks
- Rift Spikes, a Rift Gate that only opens in the Overworld
- One button. Don't land in solid rock.

## Play it

Play in the browser: https://southaceyt.itch.io/shiftworlds

## Run from source

Requires **Godot 4.7.2**. Open `project.godot` in the Godot editor and
press Play, or export the Web preset.

## Controls

- Move: A / D or ← / →
- Jump: W / Space / ↑
- Shift worlds: Space / S / E, or tap SHIFT
- Pause: P / Esc
- Touch: on-screen buttons

## What this repo holds

All game code (`scripts/`), scenes (`scenes/`), level data (`data/`),
project config and docs (`GDD.md`, `CHANGELOG.md`).

Note: the title-screen art file (`art/ui-forgegui/title-screen-kit-v2.png`)
ships in the playable itch.io build; the repo holds the full code and
scenes. The in-game sprites are runtime code-painted pixels, not raster
files.

## License

MIT — see `LICENSE`. Made by Blitz Studios.
