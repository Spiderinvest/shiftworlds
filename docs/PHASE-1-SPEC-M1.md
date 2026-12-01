# SHIFTWORLDS — Phase 1 Spec: M1 (one mechanic + one level)

**Goal:** A playable vertical slice — move, jump, SHIFT between two worlds, shift meter, 3 shards, Rift Gate, win/lose, instant restart, touch controls, save. Nothing else.

**Engine:** Godot 4.7, GDScript only. Web export target. Project at `~/workspace/game-ideas/game-off-2026/`.
**Godot binary for verification:** `~/workspace/infinite-living-world/toolchain/godot` (headless run + export).
**Authority:** This spec is the authority. `GDD.md` is the design; this file is the build contract. FreeBuff prompts below quote this spec by section — the model reads the spec first.

## §1 — Project layout

```
project.godot            (Godot 4.7, web export preset, viewport 960x540, stretch canvas_items)
scenes/
  main.tscn              (root: Main — loads title, then level)
  level_1.tscn           (TileMap x2 — one per world — + player + shards + gate + chasers)
  player.tscn            (CharacterBody2D, 32x32, code-drawn sprite)
  shard.tscn             (Area2D, 32x32, spin + bob)
  rift_gate.tscn         (Area2D, opens on level complete)
  chaser.tscn            (Area2D, shadow blob, 32x32)
  hud.tscn               (meter bar, shard counter, timer, mute button)
  touch_controls.tscn    (left/right/jump/SHIFT buttons, shown on touch devices)
scripts/
  main.gd                (state machine: TITLE -> PLAY -> WIN / LOSE -> restart)
  player_controller.gd   (move/jump/shift input, meter, phase-crash check)
  world_manager.gd       (Overworld/Underworld toggle, crossfade, meter drain/refill)
  chaser.gd              (drift toward player in Underworld, despawn on shift-out)
  shard.gd               (collect, +1, chime)
  rift_gate.gd           (open when all 3 shards OR reachable always; win on enter)
  hud.gd                 (meter/shards/timer display)
  save_manager.gd        (load/save user://shiftworlds.save.v1, sanitizer)
  touch_controls.gd      (buttons dispatch real Input actions)
  audio_manager.gd       (SFX synth via AudioStreamGenerator; music placeholder loops)
data/
  levels.json            (Level 1 layout: tile grids per world, shard positions, gate, chaser spawn)
export_presets.cfg       (web preset, 960x540)
```

## §2 — Numbers (frozen for M1 — do not tune without a spec change)

| Value | Number |
|---|---|
| Viewport | 960 x 540 |
| Tile / sprite size | 32 x 32 |
| Player move speed | 220 px/s |
| Jump velocity | -520 px/s (gravity 1400 px/s², Godot default feel) |
| Coyote time | 0.1s |
| Jump buffer | 0.1s |
| Shift meter max | 100 |
| Meter drain (Underworld) | 12.5 /s (8s of continuous dark) |
| Meter refill (Overworld) | 25 /s |
| Meter empty in Underworld | forced shift back to Overworld (no death — the lantern pulls you out) |
| Phase crash | shifting while overlapping solid ground in the target world = death |
| Chaser speed (M1) | 60 px/s drift toward player, Underworld only |
| Chaser touch | death (instant restart at checkpoint) |
| Checkpoint | level start (M1 has one checkpoint) |
| Shards in Level 1 | 3 (2 Overworld, 1 Underworld-only) |
| Par time Level 1 | 60s |

## §3 — Mechanics (exact)

1. **Move/Jump:** standard platformer. Left/Right (arrows or A/D), Jump (Z / Up / W). Coyote + buffer per §2.
2. **SHIFT (Space / SHIFT button):** toggles active world. On shift: 0.25s crossfade (world A fades out, world B fades in), SFX whoosh, screen flash (white 0.1s). Both worlds' TileMaps exist always; only the active world's tiles are solid. The inactive world renders ghosted at 35% opacity so the player can READ the other world before shifting.
3. **Shift meter:** drains only while Underworld is active; refills only while Overworld is active. At 0 in Underworld: forced shift back (no death). HUD meter bar is gold in Overworld, violet in Underworld.
4. **Phase crash:** after a shift completes, if the player overlaps a solid tile in the new active world, death: "PHASE CRASH!" + thud + 0.4s freeze + instant respawn at checkpoint. This is the core skill: read the ghost before you shift.
5. **Shards:** Area2D, spin + bob. Collect on touch: +1, chime, counter updates. Underworld shard only solid/collectible while Underworld is active (ghosted otherwise).
6. **Chaser:** spawns at the marked position once the player first enters the Underworld (M1: one chaser, mid-level). Drifts toward the player at 60 px/s while Underworld is active; freezes when Overworld is active; despawns (fades) if the player stays in the Overworld for 3s. Touch = death + respawn at checkpoint.
7. **Rift Gate:** always reachable. Entering it = level complete: fanfare, "LEVEL COMPLETE!", time + shards + deaths shown, buttons: REPLAY / NEXT (NEXT is a stub in M1 — shows "Level 2 coming in M2"). Save best (time, shards, deaths) on win.
8. **Tutorial (3 success-gated steps, on first play only):** Step 1 "MOVE — reach the glowing marker" → Step 2 "JUMP — clear the gap" → Step 3 "SHIFT — grab the ghosted shard". Arrow + glow + big verb. A step only completes on success. Skippable after Step 1 (a small SKIP link).
9. **Save:** best time/shards/deaths per level, mute, tutorial-seen. Sanitizer on load: validate + coerce every field (numbers to numbers, bools to bools), drop prototype-pollution keys, persist the repair. Corrupt save can never brick boot.
10. **Touch controls:** shown when a touch device is detected (`DisplayServer.is_touchscreen_available()` or first touch event). Left / Right / JUMP / SHIFT (gold, thumb-sized). Buttons dispatch REAL Input actions (Input.action_press / InputEventAction), never direct function calls — so the same code path serves keyboard and touch. `touch-action:none` on the canvas.
11. **Audio:** SFX synthesized (AudioStreamGenerator — no audio files needed in M1): shift whoosh, jump blip, shard chime, chaser hiss, crash thud, gate fanfare, UI click. Music: two simple looping tone patterns (bright major / shadow minor) crossfaded on shift. Mute persisted (M key + HUD button). First-tap audio unlock (web audio policy).

## §4 — Screens

- **Title:** game name SHIFTWORLDS, "One button flips the world.", big gold PLAY button (one tap → live play), mute button, best-time line (if any save exists).
- **HUD:** shift meter bar (top center), shards 0/3 (top left), timer (top right), mute (top right corner), pause (P / button).
- **Win:** "LEVEL COMPLETE!" + time / shards / deaths / best + REPLAY + NEXT (stub).
- **Lose (death):** no full screen — instant respawn at checkpoint with "PHASE CRASH!" / "CAUGHT!" toast (1s) + death counter +1. Deaths never block progress.

## §5 — Verification (Q0–Q10 + touch)

Headless self-test battery (Godot headless run + scripted scene checks; web export also checked in headless Chromium via puppeteer, same harness pattern as the HTML5 QA):

- Q0 Boot: project loads, no errors, title screen shows, PLAY visible.
- Q1 Move: player moves left/right at 220 px/s; stops on release.
- Q2 Jump: jump reaches the 2-tile gap; coyote + buffer work.
- Q3 SHIFT: world toggles; ghost opacity 35% on inactive world; crossfade ≤0.3s; SFX fires.
- Q4 Meter: drains 12.5/s in Underworld, refills 25/s in Overworld; forced shift-out at 0.
- Q5 Phase crash: shift into solid ground = death + respawn at checkpoint + toast.
- Q6 Shards: all 3 collectible (2 Overworld, 1 Underworld-only); counter 0→3.
- Q7 Chaser: spawns on first Underworld entry; drifts at 60 px/s; freezes in Overworld; touch = death + respawn.
- Q8 Win: entering Rift Gate = win screen with time/shards/deaths; save persists (best time written, reload shows it).
- Q9 Save trust: corrupt the save file (garbage bytes) → boot still succeeds, defaults applied, repair persisted.
- Q10 Touch: touch buttons dispatch real Input actions (move/jump/shift all work via button events); `touch-action:none` set.
- Q11 (extra): zero console errors in the web export; 60fps desktop headless; restart <1s.

**Phone verdict (Detreck) is the gate — headless green is not done.** M1 ships to his phone as an itch draft link once Q0–Q11 pass.

## §6 — FreeBuff web prompts (parent pastes as TEXT — never file-attach)

Model: GLM if offered, else the free default. Nothing bought. One prompt per run; verify on disk (grep/mtime) after each before the next.

**P0 — Scaffold (run first):**
> In this Godot 4.7 project, create the project scaffold exactly per docs/PHASE-1-SPEC-M1.md §1 and §2 (read that spec file first, it is the authority): 1. project.godot — Godot 4.7, viewport 960x540, stretch mode canvas_items, input actions: move_left (Left, A), move_right (Right, D), jump (Z, Up, W), shift (Space), pause (P), mute (M). 2. export_presets.cfg — web preset, 960x540. 3. data/levels.json — Level 1 layout per spec §2: two 30x17 tile grids (Overworld and Underworld), 3 shard positions (2 Overworld, 1 Underworld-only), Rift Gate position, chaser spawn, player spawn, checkpoint at level start. 4. scripts/save_manager.gd — load/save user://shiftworlds.save.v1 with a boot-time sanitizer (validate and coerce every field, drop bad keys, persist the repair). Use GDScript only, Godot 4.7 syntax. No gameplay, no scenes yet. When done, print a short summary of the files you created.

**P1 — Player + SHIFT (run after P0 verifies):**
> Extend this Godot 4.7 project per docs/PHASE-1-SPEC-M1.md §2 and §3 items 1-4 (read the spec first, it is the authority): 1. scripts/player_controller.gd — CharacterBody2D, move speed 220, jump velocity -520, gravity 1400, coyote 0.1s, jump buffer 0.1s, reads the move_left/move_right/jump/shift input actions. 2. scripts/world_manager.gd — toggles Overworld/Underworld on the shift action, 0.25s crossfade, inactive world ghosted at 35% opacity, only the active world's TileMap is solid, shift meter: drain 12.5/s in Underworld, refill 25/s in Overworld, forced shift back to Overworld at 0 (no death), phase-crash check after every shift (overlap with solid tile in the new world = death signal). 3. scenes/player.tscn + scenes/level_1.tscn — 32x32 code-drawn player sprite (gold helmet, black dreads — the hero look), two TileMaps built from data/levels.json. 4. scripts/main.gd — state machine TITLE -> PLAY -> WIN, instant restart at checkpoint on death. Use GDScript only, Godot 4.7 syntax. Do NOT change save_manager.gd, levels.json, or project.godot. Print a summary when done.

**P2 — Shards, chaser, gate, win/lose (run after P1 verifies):**
> Extend this Godot 4.7 project per docs/PHASE-1-SPEC-M1.md §3 items 5-8 (read the spec first, it is the authority): 1. scripts/shard.gd + scenes/shard.tscn — Area2D, 32x32, spin + bob, collect on touch (+1, chime signal), Underworld shard only collectible while Underworld is active. 2. scripts/chaser.gd + scenes/chaser.tscn — spawns on first Underworld entry, drifts toward the player at 60 px/s while Underworld is active, freezes in Overworld, fades out after 3s in Overworld, touch = death signal. 3. scripts/rift_gate.gd + scenes/rift_gate.tscn — entering = win: fanfare, win screen with time/shards/deaths, save best via save_manager. 4. Death handling in main.gd — "PHASE CRASH!" / "CAUGHT!" toast 1s, 0.4s freeze, instant respawn at checkpoint, death counter +1. Use GDScript only, Godot 4.7 syntax. Do NOT change player_controller.gd, world_manager.gd, or save_manager.gd. Print a summary when done.

**P3 — HUD, touch, audio, tutorial (run after P2 verifies):**
> Extend this Godot 4.7 project per docs/PHASE-1-SPEC-M1.md §3 items 9-11 and §4 (read the spec first, it is the authority): 1. scripts/hud.gd + scenes/hud.tscn — shift meter bar (gold Overworld / violet Underworld), shards 0/3, timer, mute button, pause button. 2. scripts/touch_controls.gd + scenes/touch_controls.tscn — Left/Right/JUMP/SHIFT buttons (SHIFT gold, thumb-sized), shown on touch devices, dispatch REAL Input actions (Input.action_press / InputEventAction), touch-action none. 3. scripts/audio_manager.gd — SFX via AudioStreamGenerator (shift whoosh, jump blip, shard chime, chaser hiss, crash thud, gate fanfare, UI click), two simple looping tone patterns (bright major / shadow minor) crossfaded on shift, mute persisted, first-tap audio unlock. 4. Tutorial in main.gd — 3 success-gated steps on first play (move to marker, jump the gap, SHIFT to grab the ghosted shard), arrow + glow + big verb, skippable after Step 1. 5. Title screen in main.gd — SHIFTWORLDS, "One button flips the world.", big gold PLAY button, best-time line from save. Use GDScript only, Godot 4.7 syntax. Do NOT change player_controller.gd, world_manager.gd, chaser.gd, shard.gd, or rift_gate.gd. Print a summary when done.

**After P3 verifies:** run the Q0–Q11 battery (§5), fix failures with targeted prompts, export web, itch draft, phone link to Detreck.
