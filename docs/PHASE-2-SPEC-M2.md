# SHIFTWORLDS — Phase 2 Spec: M2 (Levels 2–3, Void, missions, ranks)

**Goal:** Level 2 "Crossed Paths" + Level 3 "The Void Opens" + the third
world (Void) on the SHIFT cycle + moving platforms + timed gates +
crossing chasers + missions + Lantern Ranks + level select. M1 stays
playable and its save stays loadable — nothing in M1 regresses.

**Engine:** Godot 4.7, GDScript only. Web export target. Project at
`~/workspace/game-ideas/game-off-2026/`.
**Godot binary for verification:** `~/workspace/infinite-living-world/toolchain/godot` (headless run + export).
**Authority:** This spec is the authority. `GDD.md` is the design
(GDD §2 Levels 2–3, §4 progression, §8 M2 scope); this file is the
build contract. The FreeBuff prompts in
`docs/PROMPTS-FREEBUFF-M2.md` are self-contained and inline this spec —
the model never reads this file.

**M1 state (verified on disk, 2026-11-11):** Level 1 "Two Floors"
(Overworld/Underworld, meter, 3 shards, chaser, gate, HUD, touch,
audio, tutorial, title/win), smoke 103/103, Q0–Q11 battery 61/61, web
export clean, itch draft live. M2 builds on exactly that code — read
the on-disk files before changing them.

## §1 — Project layout (new / changed in M2)

```
data/
  levels.json            (CHANGED — was a single Level 1 object; now
                          {"levels": [L1 verbatim, L2, L3]}. L1's grids
                          and positions are copied unchanged.)
scenes/
  main.tscn              (CHANGED — was a wrapper instancing level_1.tscn;
                          now a loader root: instances the level named by
                          Main.selected_level via level_loader.gd)
  level_1.tscn           (UNCHANGED — still boots as Main, still the
                          tutorial level; its WorldManager level_index = 0)
  level_2.tscn           (NEW — mirrors level_1.tscn: Main root, two
                          TileMapLayers + WorldManager level_index = 1,
                          5 shards, 2 chasers, gate, 1 moving platform,
                          HUD + touch instances)
  level_3.tscn           (NEW — mirrors level_1.tscn: Main root, THREE
                          TileMapLayers + WorldManager level_index = 2,
                          7 shards, 2 chasers, gate, 1 float platform,
                          1 timed gate, HUD + touch instances)
  moving_platform.tscn   (NEW — AnimatableBody2D, 96x16, code-drawn)
  timed_gate.tscn        (NEW — StaticBody2D, 2 tiles tall, code-drawn)
scripts/
  main.gd                (CHANGED — class_name Main; static selected_level;
                          per-level par/best/rank via SaveManager; chaser
                          ARRAY (regular + crossing); checkpoint toasts;
                          level select + NEXT wiring; mission hooks;
                          phase-crash counter per run; tutorial UNCHANGED
                          and Level 1 only)
  world_manager.gd       (CHANGED — 3-world cycle (Overworld -> Underworld
                          -> Void -> Overworld); Void layer + Void meter
                          drain; world_changed(world_name: String) signal;
                          checkpoints array + checkpoint_reached signal;
                          get_par(); worlds come from the level dict)
  save_manager.gd        (CHANGED — LAST_LEVEL 1 -> 3; new keys bests /
                          ranks / missions / mission_progress (see §3.10);
                          new methods get_best_for / set_best_for /
                          get_rank / set_rank / get_missions /
                          set_mission_done / record_shard /
                          get_shards_collected / get_unlocked_level /
                          set_unlocked_level; legacy "best" kept as a
                          mirror of bests["level_1"]; filename UNCHANGED
                          user://shiftworlds.save.v1, SAVE_VERSION stays 1)
  chaser.gd              (CHANGED — crossing mode: crossing flag,
                          cross_interval, telegraph, cross_worlds,
                          wake_x, sync_to_world(); regular mode UNCHANGED)
  rift_gate.gd           (CHANGED — only the world_changed listener
                          signature: world_changed(world_name: String).
                          Rule UNCHANGED: gate fires in the Overworld only.)
  shard.gd               (CHANGED — Void colour set (black/gold) in
                          _make_texture; otherwise UNCHANGED)
  hud.gd                 (CHANGED — level-select buttons on the title
                          (P1); set_meter(value, world_name) with the
                          Void tint + word (P2); win screen shows the
                          rank (P2); title shows the 3 missions (P2))
  audio_manager.gd       (CHANGED in P2 only — set_world(world_name:
                          String) + a third music loop for the Void +
                          "tick" and "cross" SFX. P1 keeps calling the
                          M1 set_world(bool) — Void plays the shadow loop
                          as a placeholder until P2 lands.)
  moving_platform.gd     (NEW — class_name MovingPlatform)
  timed_gate.gd          (NEW — class_name TimedGate)
  missions.gd            (NEW — class_name Missions, RefCounted)
  level_loader.gd        (NEW — instances res://scenes/level_N.tscn)
  player_controller.gd   (UNCHANGED — move 220, jump -520, gravity 1400,
                          coyote 0.1, buffer 0.1, JUMP_CUT 0.45)
  touch_controls.gd      (UNCHANGED)
```

## §2 — Numbers (frozen for M2 — do not tune without a spec change)

M1 numbers are frozen and carry over unchanged (viewport 960x540,
tile/sprite 32x32, move 220 px/s, jump -520, gravity 1400, coyote 0.1s,
jump buffer 0.1s, meter max 100, drain 12.5/s Underworld, refill 25/s
Overworld, crossfade 0.25s, ghost 35%, chaser 60 px/s, linger 3.0s,
catch cooldown 0.6s, death freeze 0.4s, par L1 60s).

| Value | Number |
|---|---|
| Void meter drain | 25.0 /s (2x Underworld = 4s of continuous Void) |
| Void meter refill | none — meter refills ONLY in the Overworld (25/s) |
| Meter empty in Void | forced shift straight to the Overworld (skips Underworld, no death) |
| SHIFT cycle | Overworld -> Underworld -> Void -> Overworld (L3 only; L1/L2 stay 2-world) |
| Moving platform speed | 40 px/s, dwell 0.5s at each end, ping-pong A -> B -> A |
| Moving platform size | 3 tiles wide (96 px) x 16 px tall |
| Float platform bob | +/-8 px vertical, ~1.2s sine period, on top of the path |
| Timed gate window | 3.0s open after shifting INTO its open world |
| Crossing chaser interval | 6.0s per world, telegraph 1.0s before crossing |
| Crossing chaser speed | 60 px/s (same as the regular chaser) |
| Par time Level 2 | 75s |
| Par time Level 3 | 90s |
| Shards Level 2 | 5 (3 Overworld, 2 Underworld) |
| Shards Level 3 | 7 (3 Overworld, 2 Underworld, 2 Void) |
| Checkpoints | L2: spawn [2,13] + mid [22,13]. L3: spawn [2,13] + mid [17,13] |
| Rank Gold | finish + all shards + time strictly under par |
| Rank Silver | finish + all shards |
| Rank Bronze | finish |

Jump budget (why the grids are safe — verified by solver, §7):
max jump height = 520^2 / (2*1400) = 96.6 px (~3.0 tiles); max running
range = 2*520/1400 * 220 = 163 px (~5.1 tiles). Design limits: rises
<= 2 tiles on every required path; gaps <= 4 tiles centre-to-centre
(a 5-wide pit is 6 tile-centres = 192 px > 163, so it is NOT jumpable
and MUST be crossed by platform / world-shift — that is intentional).

## §3 — Mechanics (exact)

### 3.1 Three-world SHIFT cycle
1. SPACE / SHIFT button advances one step in the level's cycle:
   L1/L2 `["overworld", "underworld"]`, L3
   `["overworld", "underworld", "void"]`. The cycle comes from the
   level dict — a level with no `"void"` grid never offers the Void.
2. On shift: 0.25s crossfade (active world to 100%, the other two to
   35% ghost), SFX whoosh, screen flash (white 0.1s, M1 behaviour).
   Only the active world's TileMapLayer is solid; the other layers
   are ghosted so the player can READ them before shifting.
3. `WorldManager.world_changed` now carries the world NAME:
   `world_changed(world_name: String)`. The M1 bool signal is gone.
   `is_underworld` stays as a derived var (`world != "overworld"`,
   true in the Void too) so the gate's Overworld-only rule keeps
   working unchanged. A new `is_void: bool` var is also kept.
4. HUD world word + meter tint per world: OVERWORLD gold
   (1.0, 0.847, 0.302) / UNDERWORLD violet (0.68, 0.48, 1.0) / VOID
   deep amber (1.0, 0.72, 0.0). The Void is read first from the word
   and the black/gold palette, not from the tint alone.

### 3.2 Shift meter in three worlds
5. Drains only while Underworld (12.5/s) or Void (25.0/s) is active.
   Refills only while Overworld is active (25/s). No refill in the
   Underworld or the Void.
6. At 0 in the Underworld: forced shift back to the Overworld
   (M1 rule, no death). At 0 in the Void: forced shift STRAIGHT to
   the Overworld — it skips the Underworld, no death. Toast
   "OUT OF SHADOW!" in both cases (M1 text kept).

### 3.3 Phase crash (all worlds)
7. After every shift completes, if the player overlaps a solid tile
   in the new active world: death, "PHASE CRASH!" + thud + 0.4s
   freeze + instant respawn at the current checkpoint. The rule is
   identical in all three worlds. Forced shifts (meter empty) never
   phase-crash — M1 rule kept (`_apply_shift(forced=true)` returns
   before the crash check).

### 3.4 Shards
8. Same Area2D, spin + bob, collect on touch (+1, chime, counter).
   A shard is collectible only while its world is active (ghosted
   35% otherwise). Void shards get a black/gold colour set
   (body gold-dark, core pale gold, rim black) in `shard.gd`.
9. Every collected shard is recorded in the save by id
   `"L<level>_<world>_<tile_x>_<tile_y>"` (e.g. `"L2_underworld_16_12"`,
   from the shard's tile position — the id identifies the SHARD, not
   the order it was collected in, so replays can never double-count
   it) via `SaveManager.record_shard()` — this is what the Shadow
   Collector mission counts. Ids de-duplicate (replays re-collect
   the same id).

### 3.5 Chasers — regular (M1 behaviour, now one of two)
10. The regular chaser is unchanged: wakes on the first Underworld
    entry, drifts toward the player at 60 px/s while the Underworld
    is active, freezes in the Overworld, fades out (despawns) after
    3s in the Overworld. Touch = death ("CAUGHT!") + respawn.
    L2 spawn [14,13], L3 spawn [12,13].

### 3.6 Chasers — crossing (NEW)
11. The crossing chaser hunts in one world at a time and CROSSES on
    a timer: 6.0s per world, with a 1.0s telegraph before each cross
    (sprite flashes gold/red + toast "IT CROSSES!" + "cross" SFX in
    P2; toast only in P1). It is lethal (monitoring on) ONLY in the
    world it currently occupies; in other worlds it is a visible
    ghost (55% alpha, monitoring off) that keeps drifting toward the
    player. It NEVER fades out and NEVER freezes — crossing replaces
    the give-up rule.
12. Worlds it cycles: L2 `["overworld", "underworld"]`; L3
    `["overworld", "underworld", "void"]` (same SHIFT order).
    Speed 60 px/s, touch = death, same as the regular chaser.
13. Wake rule: dormant (hidden) until the player reaches
    `wake_x` — L2 wake_x 21, L3 wake_x 20 (player tile.x >= wake_x,
    any world). L2 spawn [24,13], L3 spawn [23,13].
14. Main drives chasers as an ARRAY (`$World/Chasers` children):
    on `world_changed`, a regular chaser gets `activate()` /
    `freeze()` (M1); a crossing chaser gets
    `sync_to_world(active_world)` and manages its own timer.

### 3.7 Moving platforms (NEW, L2) and float platforms (NEW, L3)
15. `MovingPlatform` is an `AnimatableBody2D` with
    `sync_to_physics = true` so it carries the player (set
    `constant_linear_velocity` toward the current waypoint each
    physics frame). Waypoints are tile coords from `levels.json`
    (converted x32 + 16 centre). Speed 40 px/s, dwell 0.5s at each
    end, ping-pong A -> B -> A (never teleports back).
16. A platform is solid + opaque ONLY in its own world; in other
    worlds it is ghosted 35% and non-solid (same pattern as tiles).
    Main calls `set_active(world == platform_world)` for every
    platform under `$World/Platforms` on `world_changed`.
17. L2 platform: world "overworld", waypoints [14,12] -> [21,12],
    3 tiles wide. It is the ONLY way across the 5-wide Overworld
    pit at x=16-20 (the pit is 6 tile-centres, 192 px > 163 max
    jump range — see §2).
18. A float platform is a moving platform in the Void with a
    vertical bob of +/-8 px (~1.2s sine) on top of its path.
    L3 float platform: world "void", waypoints [20,12] -> [27,12],
    bob 8. DECISION (GDD left open): the Void does NOT change
    gravity. "No gravity on some platforms" is implemented as
    bobbing rideable platforms, NOT a physics change — the frozen
    jump numbers (move 220, jump -520, gravity 1400) stay valid in
    every world, which is what makes the grids verifiable.
19. Boarding a Void platform: jump from the Overworld/UW floor and
    SHIFT mid-air into the Void to land on it (its top is 64 px
    above the floor — a 2-tile rise, inside the safe limit). Missing
    the shift drops the player back to the floor (safe) or into the
    pit (death) — the pit below is real.

### 3.8 Timed gates (NEW, L3)
20. A timed gate is a 2-tile-tall barrier (`StaticBody2D`) that
    blocks a corridor. It has `open_world` ("void" in L3) and a
    3.0s `window`. It is solid in every world EXCEPT that shifting
    INTO its open world opens it for exactly `window` seconds
    (visible countdown pips + "tick" SFX in the last second; P1
    wires the countdown, P2 adds the tick SFX).
21. If the window expires while the player overlaps the gate, the
    gate stays open (blinking) until the player leaves, then closes.
    A gate NEVER crushes or kills the player. Shifting out of the
    open world and back in re-opens it for a fresh 3.0s.
22. L3 timed gate: tiles [[15,12],[15,13]], open_world "void".
    The wall around it (x=15, rows 10-11 in the Overworld and the
    Underworld grids) is 4 tiles tall counting the gate — it cannot
    be jumped over (128 px > 96.6 max jump height).

### 3.9 Checkpoints
23. Each level has a checkpoints array in `levels.json` (spawn is
    always checkpoints[0]). `WorldManager` advances the current
    checkpoint when the player's tile matches a later checkpoint
    and emits `checkpoint_reached` — Main toasts "CHECKPOINT!".
    Death respawns at the CURRENT checkpoint (not the spawn) and
    resets the world to the Overworld with a full meter (M1 rule).
24. L2 checkpoints: [2,13], [22,13]. L3 checkpoints: [2,13],
    [17,13].

### 3.10 Save extension (migration — read save_manager.gd first)
25. Filename UNCHANGED: `user://shiftworlds.save.v1`.
    `SAVE_VERSION` stays 1. The extension is additive: old saves
    load, missing keys are filled from defaults by the existing
    `_ensure_shape()` sanitizer, and the repair is persisted. No
    filename bump is justified — nothing about the old shape is
    invalidated.
26. `LAST_LEVEL`: 1 -> 3. `unlocked_level` clamps to [1, 3].
27. New top-level keys (all added to `_KNOWN_TOP_KEYS`):
    - `"bests"`: Dictionary `"level_1" | "level_2" | "level_3"` ->
      `{time: float, shards: int, deaths: int}` (same shape as the
      legacy `"best"`).
    - `"ranks"`: Dictionary level_id -> `"" | "bronze" | "silver" |
      "gold"`.
    - `"missions"`: Dictionary mission_id -> bool (all three ids
      present, default false).
    - `"mission_progress"`: Dictionary mission_id -> int >= 0
      (kept for future missions; the launch missions do not need
      it — see §3.11).
28. Legacy `"best"` is KEPT and written as a mirror of
    `bests["level_1"]` so M1 code paths keep working. Migration in
    `_ensure_shape()`: if `"bests"` is missing/not a dict, seed
    `bests["level_1"]` from the legacy `"best"` when its time > 0,
    otherwise defaults. `get_best()` / `set_best()` keep their M1
    signatures and operate on Level 1.
29. New API: `get_best_for(level_id) -> Dictionary`,
    `set_best_for(level_id, time, shards, deaths) -> void` (only
    writes when the new time is better — best time wins; a slower
    replay never overwrites a better best),
    `get_rank(level_id) -> String`,
    `set_rank(level_id, rank: String) -> void` (only upgrades:
    "" < bronze < silver < gold; a worse run never lowers it),
    `get_missions() -> Dictionary`,
    `set_mission_done(mission_id: String) -> void`,
    `record_shard(shard_id: String) -> void`,
    `get_shards_collected() -> Array`,
    `get_unlocked_level() -> int`,
    `set_unlocked_level(n: int) -> void` (clamped to [1, 3]).
30. Sanitizer rules for the new keys: `bests` entries coerce like
    `"best"` (time float >= 0, shards int 0..7, deaths int >= 0);
    `ranks` values outside the four allowed strings become `""`;
    `missions` values coerce to bool; `mission_progress` values
    coerce to int >= 0; unknown keys dropped (existing behaviour).

### 3.11 Missions (3 launch missions, fixed set)
31. `scripts/missions.gd` — `class_name Missions extends
    RefCounted`, built with a SaveManager. Main calls it on shard
    collect and on win; it returns the list of newly completed
    mission ids and Main toasts each one:
    `"MISSION COMPLETE: <name>"` (+ fanfare SFX, reuses "fanfare").
32. Launch missions (exact conditions):
    - `"shadow_collector"` — "Shadow Collector": collect 5
      Underworld shards in total (cumulative across levels and
      runs, counted from `shards_collected` ids containing
      `"_underworld_"`). Total Underworld shards in the game is
      exactly 5 (L1 1 + L2 2 + L3 2), so this is the UW
      completionist mission.
    - `"clean_run_2"` — "Clean Run": finish Level 2 with ZERO
      phase crashes on the winning run (`phase_crashes == 0`;
      chaser/fall deaths are allowed).
    - `"beat_par_1"` — "Beat the Clock": finish Level 1 with
      time strictly under par (time < 60.0s).
33. Mission state persists in the save (`"missions"` dict). The
    title screen lists the three missions with DONE / -- status.
    DECISION (GDD left open): the launch set is FIXED — the
    "rotating" part of GDD §4 is cut for M2. A time-based rotation
    needs a clock, more save state, and QA surface the jam does
    not need; the three fixed missions already supply the replay
    layer. Rotation is post-jam, community-voted.

### 3.12 Lantern Ranks (per level)
34. Computed in Main on every win from the run just finished:
    Bronze = finished. Silver = finished + all shards of that
    level. Gold = finished + all shards + time strictly under par.
    (Par itself is not Gold — the run must beat it.)
35. Stored per level in `save["ranks"]` via `set_rank()` — upgrades
    only. The win screen shows `"RANK: GOLD"` (etc.) and
    `"NEW BEST RANK!"` when the stored rank just improved. The
    title level-select shows each level's best rank.

### 3.13 Level select + NEXT
36. The title screen shows three level buttons (LEVEL 1/2/3) with
    each level's best time / shards / rank, plus PLAY (plays the
    selected level; default selected = Level 1). A level with
    index > `unlocked_level` is dimmed, shows a lock mark, and is
    not pressable. Tapping an unlocked level button selects it AND
    starts it immediately (one tap -> live play, formula rule).
37. `unlocked_level` starts at 1. Winning Level 1 unlocks Level 2;
    winning Level 2 unlocks Level 3. Winning Level 3 unlocks
    nothing further.
38. NEXT on the win screen: current level < 3 -> loads the next
    level (selected = current + 1, auto-start). Current level == 3
    -> NEXT shows "All levels cleared!" (reuse the M1
    `_next_note_label` pattern). REPLAY reloads the same level
    with a fresh timer (M1 `_auto_start` pattern).
39. Level loading (no autoload — matches M1's static pattern):
    `main.gd` gains `class_name Main` and
    `static var selected_level: int = 1`. NEW `scripts/level_loader.gd`
    (extends Node): on `_ready()` it instances
    `"res://scenes/level_%d.tscn" % Main.selected_level` as a
    child. `scenes/main.tscn` (the project's main scene) becomes a
    loader root running `level_loader.gd`. Static vars survive a
    scene reload, which is what M1's `_auto_start` already relies
    on — REPLAY and NEXT both go through `reload_current_scene()`.

### 3.14 Audio (three worlds)
40. `AudioManager.set_world(world_name: String)` (P2) replaces
    `set_world(is_underworld: bool)`. Three pre-rendered loops
    (same `_make_music_stream` pattern as M1): bright C-major
    (Overworld), shadow minor (Underworld), and a NEW slow low
    minor figure for the Void. Crossfade 0.25s: the active world's
    loop at 0 dB, the others at -60 dB.
41. New SFX (P2): `"tick"` (timed-gate countdown blip, last second)
    and `"cross"` (crossing-chaser telegraph sting). The seven M1
    SFX names are unchanged.
42. SEQUENCING NOTE: P1 keeps calling the M1 `set_world(bool)`
    (Void plays the shadow loop as a placeholder). P2 rewrites
    `audio_manager.gd` and Main's `_on_world_changed` together to
    pass the world name. Do not half-migrate the call in P1.

### 3.15 Tutorial (UNCHANGED)
43. The 3-step success-gated tutorial runs on Level 1, first play
    only, exactly as in M1 (markers [6,13], gap x=11-12, UW shard
    [22,10]; SKIP after Step 1; `tutorial_seen` persisted). Levels
    2–3 have NO tutorial — they teach by layout (the level-select
    screen and the ghost preview carry the instruction). Main's
    tutorial code only runs when `selected_level == 1`.

## §4 — Screens

- **Title:** SHIFTWORLDS, "One button flips the world.", big gold
  PLAY button, mute button, best-time line (M1 kept) PLUS: three
  level buttons (LEVEL 1/2/3) each showing best time / shards /
  rank and a lock mark when locked; three mission lines with DONE
  / -- status. Selecting a level starts it immediately.
- **HUD:** meter bar top centre (gold / violet / deep amber per
  world + word OVERWORLD / UNDERWORLD / VOID), shards top left
  (0/5 in L2, 0/7 in L3), timer top right, mute + pause (M1 kept).
  Timed-gate countdown pips appear over the gate (drawn by the gate
  itself, not the HUD). Mission-complete toasts reuse `show_toast`.
- **Win:** "LEVEL CLEARED!" + time / par / shards / deaths / best
  + `"RANK: <BRONZE|SILVER|GOLD>"` + `"NEW BEST RANK!"` when the
  stored rank improved + REPLAY + NEXT (loads the next level, or
  "All levels cleared!" on Level 3).
- **Lose (death):** unchanged from M1 — instant respawn at the
  current checkpoint with "PHASE CRASH!" / "CAUGHT!" / "WHOOSH!"
  toast + death counter +1. Deaths never block progress.
- **Checkpoint:** toast "CHECKPOINT!" on reaching a mid-level
  checkpoint (no full screen).

## §5 — Verification (Q12–Q22 + Q11 re-run)

Headless self-test battery (same harness pattern as M1: Godot headless
run + scripted scene checks; web export checked in headless Chromium).
Each Q states exactly what to assert. Q0–Q11 (M1) must still pass —
run the M1 battery first, then Q12–Q22.

- Q12 Void cycle: SHIFT cycles Overworld -> Underworld -> Void ->
  Overworld on Level 3 (and only there — L1/L2 stay 2-world);
  inactive layers ghost at 35%; crossfade <= 0.3s; HUD word reads
  VOID with the amber meter; the Void music loop plays (P2).
- Q13 Void meter: drains 25.0/s in the Void (100 -> 0 in 4.0s);
  refills 25/s in the Overworld only (no refill in the Underworld
  or the Void); meter empty in the Void = forced shift STRAIGHT to
  the Overworld, no death; meter empty in the Underworld = forced
  shift to the Overworld (M1 behaviour preserved).
- Q14 Float platforms: the L3 Void float platform carries the
  player across the end pit (x=20 -> x=27); the bob is visible
  (platform y oscillates +/-8 px); the platform is ghosted and
  non-solid in the Overworld/Underworld — the player cannot stand
  on it outside the Void; boarding needs the mid-air shift.
- Q15 Timed gates: the L3 gate blocks the corridor in the
  Overworld and the Underworld; shifting into the Void opens it
  for exactly 3.0s (countdown visible, tick SFX in the last
  second); the player can walk through inside the window; the
  window expiring while the player overlaps the gate keeps it open
  until the player leaves, then it closes; shifting out and back
  into the Void re-opens it for a fresh 3.0s.
- Q16 Moving platforms: the L2 Overworld platform carries the
  player across the 5-wide pit (x=14 -> x=21); speed 40 px/s;
  dwell 0.5s at each end; ping-pong (never teleports); solid only
  in the Overworld (ghosted in the Underworld); the UW bridge
  below is a separate, valid route for the first half of the pit.
- Q17 Crossing chaser: telegraphs exactly 1.0s before crossing
  (sprite flash + "IT CROSSES!" toast); crosses worlds on the
  6.0s interval; lethal only in its current world (touch in the
  other world does nothing); never fades out after 3s in the
  Overworld (unlike the regular chaser); drifts 60 px/s; touch =
  death + respawn at the current checkpoint.
- Q18 L2/L3 win + per-level bests: winning L2 writes
  `bests["level_2"]` and does NOT touch `bests["level_1"]`;
  winning L3 writes `bests["level_3"]`; replaying a level slower
  does not overwrite a better best; winning L1 unlocks L2
  (`unlocked_level` 1 -> 2); winning L2 unlocks L3.
- Q19 Ranks: finish alone -> Bronze; finish + all shards ->
  Silver; finish + all shards + under par -> Gold; par exactly
  (time == par) is NOT Gold; the win screen shows the rank; a
  worse run never lowers the stored rank (finish a Gold level with
  0 shards -> rank stays Gold).
- Q20 Missions: Shadow Collector completes on the 5th Underworld
  shard (cumulative across levels/runs) with the
  "MISSION COMPLETE: Shadow Collector" toast; Clean Run completes
  on a Level 2 win with 0 phase crashes (a run with 1 phase crash
  does NOT complete it, even if won); Beat the Clock completes on
  a Level 1 win under 60.0s; all three persist across a reload.
- Q21 Level select + NEXT: the title shows 3 level buttons with
  correct lock states (L2 locked until L1 is won, L3 locked until
  L2 is won); a locked button cannot start its level; NEXT on a
  Level 1 win loads Level 2; NEXT on a Level 2 win loads Level 3;
  NEXT on a Level 3 win shows "All levels cleared!"; REPLAY
  reloads the same level with a fresh timer (elapsed 0.0).
- Q22 Old-save migration: write a v1 M1 save by hand (no `bests` /
  `ranks` / `missions` keys, legacy `best` set, `unlocked_level`
  1) -> boot succeeds with zero errors; `bests["level_1"]` is
  seeded from the legacy `best`; `ranks` is empty; all missions
  are false; `unlocked_level` is preserved. Then corrupt the save
  (garbage bytes) -> boot still succeeds, defaults applied, repair
  persisted (Q9 re-run).
- Q11 re-run: zero console errors in the web export; 60fps desktop
  headless; restart <1s; REPLAY works per level (L1, L2, L3).

**Phone verdict (Detreck) is the gate — headless green is not done.**
M2 ships to his phone as an itch draft update once Q12–Q22 pass.

## §6 — FreeBuff runs + cut list

Three sequential runs, prompts in `docs/PROMPTS-FREEBUFF-M2.md`:
M2-P0 (WorldManager 3-world cycle + Void, SaveManager extension,
`levels.json` with L2+L3, PLUS the two call-site rewrites the signal
change forces: `main.gd` and `rift_gate.gd` listener signatures — see
the prompt) -> M2-P1 (level_2/level_3 scenes, moving platforms, timed
gates, crossing chaser, level loading, level select, NEXT wiring) ->
M2-P2 (missions + ranks, HUD Void colours + rank display, audio third
loop + new SFX). Verify on disk after each run before the next; then
run the Q12–Q22 battery.

**M2 does NOT include (cut list — the wall, not a suggestion):**
currency shop; Level 4 (M3 only if M2 verifies); daily objectives;
leaderboards; mission rotation (3 fixed launch missions — §3.11);
particles / screen shake on phase crash (M3 polish); Blender key art
(M3); new chaser types beyond the crossing chaser; any gravity change
in the Void (§3.7 decision 18); a separate missions screen (missions
live on the title screen + toasts); paid anything (jam build is free).

## §7 — Appendix: exact level layouts (verified by solver)

Grids are 30 wide x 17 tall, tile 32. `"#"` solid, `"."` empty.
Positions are TILE coords `[x, y]`, origin top-left.
Jump budget: max height 96.6 px (~3.0 tiles), max running range
163 px (~5.1 tiles). How the grids were checked: a grid solver
(`/tmp/m2_grid_check.py`, scratch, not shipped) runs a BFS over
(player tile, world) states with walk / jump (dx <= 5 tiles, rise
<= 2 tiles in phase 1, <= 3 in phase 2) / fall / shift-to-next-world
(phase-crash rule enforced: the centre tile must be empty in the
target world), with moving platforms granting support along their
whole path and timed-gate tiles passable only in their open world.
It also re-checks Level 1 as a control: L1 passes, with its
Underworld shard needing the known 3-tile rise (Q6 proved it
in-game). Results: L2 and L3 ALL PASS with every required path at
<= 2-tile rises; every shard, both checkpoints per level, and both
gates reachable. The solver cannot check platform TIMING (the
platform must actually be there when the player jumps) — that is
Q16/Q14's job in the live battery, not the solver's.

### Level 2 — "Crossed Paths" (par 75s, 5 shards)
- player_spawn [2, 13]; checkpoints [[2, 13], [22, 13]];
  gate [28, 13]; chaser_spawn [14, 13];
  crossing_chaser_spawn [24, 13], wake_x 21.
- Shards: [5, 12] overworld; [13, 12] overworld; [16, 12]
  underworld; [24, 12] underworld; [26, 12] overworld.
- Platforms: [{world "overworld", waypoints [[14, 12], [21, 12]],
  speed 40, wait 0.5, width 3}].
- Overworld rows 0-13: all `"."` (30 dots each).
  Rows 14, 15, 16: `#########...####.....#########`
  (9 solid, 3 gap, 4 solid, 5 pit, 9 solid — the 3-wide gap at
  x=9-11 is jumpable; the 5-wide pit at x=16-20 is not).
- Underworld rows 0-9: all `"."`.
  Rows 10, 11, 12, 13: `..................#...........`
  (18 dots, `#` at x=18, 11 dots — a 4-tall wall, too tall to jump).
  Rows 14, 15, 16: `##################...#########`
  (18 solid, 3 gap, 9 solid — the bridge ends at x=17; the gap at
  x=18-20 is under the wall).

### Level 3 — "The Void Opens" (par 90s, 7 shards)
- player_spawn [2, 13]; checkpoints [[2, 13], [17, 13]];
  gate [28, 13]; chaser_spawn [12, 13];
  crossing_chaser_spawn [23, 13], wake_x 20.
- Shards: [4, 12] overworld; [8, 12] underworld; [12, 12] void;
  [18, 12] overworld; [20, 12] underworld; [24, 10] void;
  [27, 12] overworld.
- Platforms: [{world "void", float true, waypoints [[20, 12],
  [27, 12]], speed 40, wait 0.5, width 3, bob 8}].
- Timed gates: [{tiles [[15, 12], [15, 13]], open_world "void",
  window 3.0}].
- Overworld rows 0-9: all `"."`.
  Rows 10, 11: `...............#..............`
  (15 dots, `#` at x=15, 14 dots — the wall around the gate).
  Rows 12, 13: all `"."`.
  Rows 14, 15, 16: `#######...############.....###`
  (7 solid, 3 gap at x=7-9, 12 solid, 5 pit at x=22-26, 3 solid).
- Underworld rows 0-9: all `"."`.
  Rows 10, 11: `...............#..............` (same wall at x=15).
  Rows 12, 13: all `"."`.
  Rows 14, 15, 16: `######################.....###`
  (22 solid x=0-21, 5 gap at x=22-26, 3 solid — the bridge runs
  under the whole gate corridor, so the player can stand in the
  Underworld at the wall and shift onward to the Void; without
  this floor the route would need a mid-air double shift over a
  pit, which the solver caught and this layout fixes).
- Void rows 0-13: all `"."`.
  Rows 14, 15, 16: `..........##########..........`
  (10 dots, 10 solid x=10-19, 10 dots — the Void has floor ONLY
  under the gate corridor; entering the Void at x<10 or x>19 is
  a fall. The end pit x=20-29 is crossed on the float platform.)

### Level 1 — unchanged (copied verbatim into the new levels.json)
- player_spawn [2, 13]; checkpoint [2, 13]; gate [28, 13];
  chaser_spawn [16, 13]; shards [8, 12] overworld, [15, 12]
  overworld, [22, 10] underworld; par 60s. Grids exactly as on
  disk in `data/levels.json` today (single-object file) — the M2-P0
  prompt inlines them in full.
