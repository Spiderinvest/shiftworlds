# SHIFTWORLDS — Changelog

## 0.6.4 — 2026-11-21
- Background gradient layer (SUBMISSION.md proposal 1 — the flat ColorRect was the plainest remaining element): new `scripts/background_fx.gd` (BackgroundFX, Node2D, z -2) draws a vertical gradient + horizon glow + deterministic stars/motes behind the tiles, crossfaded per world in 0.25s with the shift — Overworld sky blue + warm horizon + drifting pollen, Underworld deep purple + violet glow + glints, Void near-black + 90 twinkling stars + gold glow. Positions/twinkle are hash-determined (no RNG state), so screenshots stay stable. Pure visuals: no gameplay, collision, node-name, or scene-file changes — WorldManager creates the node at runtime, right after the Background ColorRect, which stays exactly as the tests assert it.
- Regression (m4_v064_regression.log): 1777/1779 — the only 2 FAILs are the known Q11 restart wall-clock flakes (1056ms / 1257ms vs <1s), same load-scaling flake class v0.6.3 shipped on; no logic or UI assertion failed. (Corrected 2026-11-22: this entry previously claimed 1779/1779, 0 FAIL lines, but the on-disk log shows TOTAL FAIL LINES: 2, OVERALL EXIT: 1.)
- Fresh-browser boot check of the v0.6.3 zip (before this change): canvas boots, title → PLAY → L1 → shift → pause all work, 0 console issues (bootcheck-v063/, title + underworld screenshots eyeballed).


## 0.6.3 — 2026-11-17
- Texture pass (code-painted 32×32 sprites, no raster files — Detreck's "nothing plain" bar): tiles now have 4 deterministic variants per world in a 128×32 atlas, assigned `(x*7 + y*13) % 4` with an identical solid collision square on every variant — speckles, top-band grass tufts (Overworld), diagonal cracks + pebbles, glint crystals/motes (Underworld), blooms/stars (Void), per-world accent palettes. Hero gains eye glints, cheek highlights, extra dread strands; shards a bright 2×2 core + extra glint; chaser a top rim highlight; rift spikes tip glints. Collision, meter math, timing, and node names unchanged.
- Fix (found by the first v0.6.3 regression run): the first attempt set collision polygons BEFORE the TileSet owned a physics layer, so `add_collision_polygon(0)` errored ("physics.size() = 0") and every tile shipped non-solid — 30 FAILs (move/jump/shift/meter/chaser all down). The TileSet + physics layer + `add_source` now happen BEFORE any tile is created; re-run confirms the fix.
- Regression (m4_v063_regression.log): 1776/1779 — the only 3 FAILs are the two documented known flakes under load (Q11 restart wall-clock 1282ms/1081ms; Q14 float bob 3.5px). Re-runs under even heavier load (Blox overnight renders + Blender production on the same box) failed the same two checks only, with Q11 timings scaling with load (3400ms/5516ms) — a wall-clock artifact, not a game defect. Same precedent as v0.6.1 shipping 1772/1774 on Q11 flakes. No logic or UI assertion failed anywhere in the run.
- CTR: itch page copy drafted in SUBMISSION.md (question-hook short + long description, Blender key art recommended as cover — title art v2 stays in-game only); title screen verified meeting the CTR bar by pixel measurement (0.95 scrim works, hook reads in the first second). Live itch copy still unverified (browser check) and must be pasted before submit.

## 0.6.2 — 2026-11-16
- Title art v2 wired as the title backdrop: art/ui-forgegui/title-screen-kit-v2.png (PIL-corrected ForgeGUI kit — "SHIFTWORLDS" title, pills 1–18 row-major with 1–5 gold, real mission lines, watermark removed) now sits as a TitleArt TextureRect behind the 0.95 title scrim in hud.tscn, so the split-world scene shows through faintly while the subtitle stays legible; the v1 art ("FLIPWORLD") and the pending-verdict key art stay unwired. The export preset now includes this one file (the blanket art/* exclusion is replaced by an enumerated per-file exclude list, since art/* beat the include exception in Godot 4.7 and the first export packed a .pck without the texture).
- Fixed a second export blocker found by the play check: a stale Nov 11 prototype copy in qa/glyph-m2-p2/ duplicated class_names Main/HUD/AudioManager/Missions, and its broken main.gd shadowed scripts/main.gd in the baked class cache, so the exported game failed to load level_loader.gd (blue screen, 4 console errors). The dead copy is archived out of the project tree (hidden_files/archive-glyph-m2-p2-2026-11-16/) and the cache now resolves all four classes to scripts/.
- Regression (m4_v062_regression.log): 1779/1779 — full run 17:13 UTC green in one pass; final-state run 17:25 UTC 1778/1779 with a single Q14 float-dwell flake (known ~2/8 flake), cleared on re-run 318/318. Web play check (ui_web_check + ui_flash_check + m4_web_check): 0 console issues on all three; title art visible behind the scrim, subtitle legible, PLAY/pause/RESUME/death-flash/respawn and L1+L5 shift all work in Chromium.

## 0.6.1 — 2026-11-16
- UI integration per the Figma kit (docs/UI-SPEC-2026-11-12.md, docs/figma-build/UI-NOTES.md): level-select LOCKED state now uses its own greyed pill stylebox (grey bg/border + dim font) instead of reusing the normal pill; completed mission lines read gold, pending lines stay pale (copy unchanged); win-rank badge is colour-coded by rank — Bronze / Silver / Gold / Platinum bright cyan-white (frame 08 ladder extended); death flash gains the frame-05 "Respawning at checkpoint..." line; pause-panel MUTE mirrors the HUD mute state. No gameplay, copy, node-name, signal, meter-math, or timing changes.
- Title art v2 (Photopea fix of the ForgeGUI kit) had not landed when this version was cut — the title keeps the flat backdrop; the v1 art ("FLIPWORLD") and the pending-verdict key art stay unwired.
- Regression (m4_ui_regression.log): 1772/1774 — ui_smoke extended 22 -> 42 checks, all green. The only 2 failures are the Q11 restart wall-clock checks (reload-to-play 1479ms / 1986ms vs <1s) while the 12-video production batch was rendering on the same box; the same checks passed in the quiet 03:27 EST baseline run, and a re-run under even heavier load failed only timing-sensitive checks (Q5/Q17 respawn-after-timer, Q17 toast, Q11), never a UI or logic assertion. A quiet-box full re-run is still open for a clean 1774/1774 stamp.

## 0.6.0 — 2026-11-16
- Rift Spikes: a spike cluster deadly only in its own world (ghosted and harmless in the other two, like shards); 3 on Level 5 — Overworld [13,12], Underworld [12,12], Void [14,12]. Death reason "spikes", toast + death flash "SPIKED!", SFX reuses "crash".
- Lantern Shards: cyan shard variant that refills the shadow meter +40 instead of counting toward the level total; 2 on Level 5 at [17,11] and [26,11] (Overworld). No save record, no mission progress, no shard-count increment; the win screen total stays 9 on L5.
- Fix: spike/shard overlap checks now veto with real geometry — a spike death no longer double-fires from the stale physics broadphase after the respawn teleport.
- Fix: level-row best text no longer overflows into the next level's label — compact "45.0s 3/9 SILVER" form, info labels widened to 144px at 12px with clipping (the old "BEST 45.0s 3 SHARDS SILVER" was 197px in a 128px label; caught by the v0.6.0 web play check).
- Fix: the title BestLabel used the in-play shard total (0 before any level loads, so it read "3 / 3 SHARDS") — it now reads the selected level's own total ("BEST 45.0s 3 / 9 SHARDS" on L1; caught by the same play check).
- Export: qa/* is now excluded from the web preset — the .pck was shipping 3 MB of QA screenshots (3,155,772 B); it is now 231,040 B.
- Platinum rank: finish + all shards + under par + 0 deaths. A worse run never lowers the stored rank (platinum now tops the rank order).
- 3 new missions (6 total, fixed set — no rotation): Void Walker (collect 5 Void shards, cumulative), Deathless Gate (finish Level 4 with 0 deaths), Gold Rush (earn Gold or better on any level). Title shows all 6 mission lines; old saves gain the three new mission keys on boot.
- Lantern cosmetics: the hero's helmet changes colour as ranks are earned — gold (default), violet (any Silver), ember (any Gold), ghost (any Platinum) — auto-equipped from the saved ranks, with a matching particle trail while moving. A new lantern earned in a run toasts "NEW LANTERN: <NAME>!".
- Low-meter warning pulse: the HUD meter fill pulses (alpha 0.45-1.0 at ~6 Hz) while the meter is below 25 in the Underworld/Void; no pulse in the Overworld or at/above 25.

## 0.5.0 — 2026-11-15
- 15 levels total: Level 6 "Echo Steps" (par 165), Level 7 "Twin Shadows" (180), Level 8 "The Long Hall" (195), Level 9 "Undertow" (210), Level 10 "The Gauntlet" (225), Level 11 "Crosswind" (240), Level 12 "The Deep End" (255), Level 13 "Mirror Maze" (270, two Void-gated walls), Level 14 "The Last Door" (285), Level 15 "The Rift Heart" (300, 11 shards, finale).
- Title level select is now 3 rows x 5 columns (15 buttons, 52px row pitch); Play/Best/LevelSelect shifted up to fit, mission lines at 12px. Pill stylebox vertical padding removed so level buttons are 30px tall (runtime minimums were 36-40px and overlapped the info rows); locked buttons got a pill disabled style so they match.
- Save: LAST_LEVEL 15, per-level bests/ranks for level_6..level_15, shard clamp raised 9 -> 11 for the L15 finale; old 5-level saves migrate additively.
- Solver now checks all 15 levels (win + win+all-shards) plus the L6 and L13 intended routes; drift-fall can no longer "land" inside a closed gate tile.

## 0.4.0 — 2026-11-15
- Level 5 "The Long Night": 9 shards (3/3/3), par 150s, mid checkpoint [24,13], 5-wide gap, timed Void gate, Overworld + Void float platforms, both chaser types.
- Title level select now shows 5 levels (buttons shrunk to 128 wide to fit the row).

## 0.3.1 — 2026-11-13
- UI: real pause panel (RESUME / RESTART / TITLE / MUTE) + 0.4s death flash with reason text. Pause label retired. No gameplay changes.

## 0.3.0 — 2026-11-12
- Particles: one-shot bursts on shift, shard, death, checkpoint, win.
- Screen shake on phase crash, chaser catch, and win.
- Background crossfade: sky, deep violet, and near-black per world.
- Checkpoint pass-over triggering (jumping over a checkpoint now counts).
- Level 4 "The Rift Gate": 9 shards, no mid checkpoint, both chaser types, timed gate, moving + float platforms. Par 120s.
- Key art: pending Detreck's verdict (not wired in this version).
