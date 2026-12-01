# SHIFTWORLDS — Phase 3 Spec: M3 (polish + juice, Level 4, key art)

**Goal:** Juice the game feel (particles, screen shake, per-world
background crossfade), fix checkpoint pass-over triggering, add Level 4
"The Rift Gate" (everything combined, no checkpoints), wire the Blender
key art in IF Detreck approves it, and stamp the first versioned
release. M1 + M2 stay playable and their saves stay loadable — nothing
in M1/M2 regresses.

**Engine:** Godot 4.7, GDScript only. Web export target. Project at
`~/workspace/game-ideas/game-off-2026/`.
**Godot binary for verification:** `~/workspace/infinite-living-world/toolchain/godot` (headless run + export).
**Authority:** This spec is the authority. `GDD.md` is the design
(GDD §2 Level 4, §5 art, §8 M3 scope); this file is the build
contract. The FreeBuff prompts for M3 are self-contained and inline
this spec — the model never reads this file.

**M2 state (verified on disk, 2026-11-11):** Levels 1–3, Void world,
crossing chasers, timed gates, moving/float platforms, missions, ranks,
level select, audio (3 loops + 9 SFX). Full regression 730/730
(save 13/13, P1 23/23, P2 26/26, P3 107/107, Q0–Q11 61/61, M2-P0 59/59,
M2-P1 99/99, M2-P2 65/65, Q12–Q22 277/277), web export clean, itch
DRAFT live (Levels 1–3). M3 builds on exactly that code — read the
on-disk files before changing them.

**PHONE-VERDICT CAVEAT (queue step 1 note):** Detreck's M2 phone
verdict is still pending as of this spec. If it flags M2 fixes, those
fixes go into the M3 build FIRST, before Level 4 — the build step
checks the checkpoint (`goals/shiftworlds-game-off-2026-entry/
hidden_files/work-loop-state.md`) and the daily log for his verdict
before starting P1. Level 4 is "only if M2 verifies clean" (GDD §8);
M2 verified clean ON THE BOX (730/730). The phone verdict can still
reprioritise fixes over new content.

**KEY-ART GATE (his call, not the build's):** The Blender key art is
DONE (v1 + fix round, verified 2026-11-11 — see `art/ART-NOTES.md`),
but Detreck has not approved it yet. NOTHING in §3.10 ships until he
does. If there is no verdict when P2 runs, P2 skips §3.10 entirely,
records it as pending, and ships the rest. Never swap art he has not
approved.

## §1 — Project layout (new / changed in M3)

```
VERSION                  (CHANGED — was "0.0.1" (M1/M2 never stamped
                          it); M3 stamps the first versioned release:
                          "0.3.0". See §3.12.)
CHANGELOG.md             (NEW — project root; first entry is M3)
data/
  levels.json            (CHANGED — {"levels": [L1, L2, L3 verbatim, L4]}.
                          L1–L3 grids and positions copied unchanged.)
scenes/
  level_1.tscn           (CHANGED — Background ColorRect only; see §3.3.
                          No gameplay node moves.)
  level_2.tscn           (CHANGED — Background ColorRect only.)
  level_3.tscn           (CHANGED — Background ColorRect only.)
  level_4.tscn           (NEW — mirrors level_3.tscn: Main root, THREE
                          TileMapLayers + WorldManager level_index = 3,
                          9 shards, 2 chasers (regular + crossing), gate,
                          1 moving platform (Overworld), 1 float platform
                          (Void), 1 timed gate, Background, HUD + touch)
  hud.tscn               (CHANGED — LevelButton_4 + LevelInfo_4 nodes;
                          TitleArt TextureRect + dim overlay ONLY if the
                          key art is approved (§3.10))
scripts/
  main.gd                (CHANGED — screen shake (§3.2); Particles node
                          wiring (§3.1); level bounds 3 -> 4 (NEXT,
                          level select, unlock — §3.6); nothing else)
  world_manager.gd       (CHANGED — checkpoint pass-over rule (§3.4);
                          background colour lerp (§3.3); nothing else)
  save_manager.gd        (CHANGED — LAST_LEVEL 3 -> 4; _KNOWN_LEVELS +
                          "level_4"; bests/ranks defaults for level_4;
                          unlocked clamp [1, 4]; migration additive, see
                          §3.6. Filename UNCHANGED
                          user://shiftworlds.save.v1, SAVE_VERSION stays 1)
  hud.gd                 (CHANGED — level-button loops range(1,4) ->
                          range(1,5); show_title range(3) -> range(4);
                          TitleArt show/hide ONLY if approved (§3.10).
                          Mission loop UNCHANGED (3 missions).)
  particles.gd           (NEW — class_name Particles, RefCounted-free
                          Node2D; one-shot CPUParticles2D bursts, see §3.1)
  audio_manager.gd       (UNCHANGED — no new SFX in M3; the 9 existing
                          SFX cover every M3 event. See §3.9.)
  chaser.gd              (UNCHANGED)
  moving_platform.gd     (UNCHANGED)
  timed_gate.gd          (UNCHANGED)
  missions.gd            (UNCHANGED — the 3 fixed launch missions stay
                          fixed. No Level 4 mission in M3.)
  shard.gd               (UNCHANGED)
  rift_gate.gd           (UNCHANGED — gate fires in the Overworld only)
  player_controller.gd   (UNCHANGED — move 220, jump -520, gravity 1400,
                          coyote 0.1, buffer 0.1, JUMP_CUT 0.45)
  touch_controls.gd      (UNCHANGED)
  level_loader.gd        (UNCHANGED — instances res://scenes/level_%d.tscn)
tests/
  m3_smoke.gd            (NEW — juice smoke: particles spawn, shake
                          bounds, background lerp, checkpoint pass-over)
  q23_q32_battery.gd     (NEW — Q23–Q32, same harness pattern as
                          q12_q22_battery.gd: real boot through main.tscn,
                          real Input actions, prints
                          "Q23 Q32 BATTERY: X/Y PASS", quits 0 on green)
```

## §2 — Numbers (frozen for M3 — do not tune without a spec change)

M1/M2 numbers are frozen and carry over unchanged (viewport 960x540,
tile/sprite 32x32, move 220 px/s, jump -520, gravity 1400, coyote 0.1s,
jump buffer 0.1s, meter max 100, drain 12.5/s Underworld, 25.0/s Void,
refill 25/s Overworld, crossfade 0.25s, ghost 35%, chaser 60 px/s,
linger 3.0s, catch cooldown 0.6s, death freeze 0.4s, pars L1 60s /
L2 75s / L3 90s, platform speed 40 px/s, dwell 0.5s, bob +/-8 px,
gate window 3.0s, crossing interval 6.0s, telegraph 1.0s).

| Value | Number |
|---|---|
| Particle: shift burst | 14 particles, world colour, speed 120 px/s, lifetime 0.45s, gravity 0 |
| Particle: shard burst | 10 particles, shard colour, speed 90 px/s, lifetime 0.40s, gravity 0 |
| Particle: death burst | 18 particles, crash red (1.0, 0.25, 0.35), speed 160 px/s, lifetime 0.55s, gravity 260 |
| Particle: checkpoint burst | 8 particles, gold, speed 70 px/s, lifetime 0.40s, gravity 0 |
| Particle: win burst | 26 particles, gold, speed 140 px/s, lifetime 0.70s, gravity 120 |
| Particle texture | 4x4 white ImageTexture generated in code, tinted per burst (no asset file) |
| Particle lifetime cap | every burst node freed at lifetime + 0.1s; no burst node alive after 2s |
| Shake: phase crash | max offset 8 px, duration 0.35s |
| Shake: caught | max offset 6 px, duration 0.30s |
| Shake: win | max offset 3 px, duration 0.40s |
| Shake: shift | NONE (it fires constantly; shaking every shift is nauseating) |
| Shake target | $World position only — the HUD never moves |
| Background: Overworld | sky (0.31, 0.69, 0.91) |
| Background: Underworld | deep violet (0.16, 0.08, 0.32) |
| Background: Void | near-black (0.04, 0.03, 0.06) |
| Background lerp time | 0.25s (same CROSSFADE_TIME as the layer crossfade) |
| Checkpoint trigger | tile.x >= cp.x AND abs(tile.y - cp.y) <= 1 (was: exact tile equality) |
| Par time Level 4 | 120s |
| Shards Level 4 | 9 (3 Overworld, 3 Underworld, 3 Void) |
| Checkpoints Level 4 | spawn [2,13] ONLY — no mid checkpoint (the finale) |
| Level 4 chasers | regular spawn [12,13]; crossing spawn [24,13], wake_x 20 |
| Level 4 timed gate | tiles [[15,12],[15,13]], open_world "void", window 3.0 |
| Level 4 platforms | OW [16,12] -> [21,12]; Void float [22,12] -> [27,12], bob 8 |
| VERSION | 0.3.0 (first stamped version; M1/M2 shipped unstamped at 0.0.1) |

Jump budget (unchanged — the L4 grid was checked against it, §7):
max jump height = 520^2 / (2*1400) = 96.6 px (~3.0 tiles); max running
range = 2*520/1400 * 220 = 163 px (~5.1 tiles) by continuous-time math.
MEASURED on the box (2026-11-12, Godot discrete integration): a real
jump covers ~183 px, and a coyote-time jump from a floor edge reaches
~205 px past that edge. So a pit is unjumpable only if its edge-to-edge
gap exceeds ~205 px: the L4 platform pit is 7 tiles (224 px) for that
reason. Design limits: rises <= 2 tiles on every required path; the
platform pit is 7 wide (see §7 note); the 3-wide end pit stays jumpable.

## §3 — Mechanics (exact)

### 3.1 Particles (NEW)
1. `scripts/particles.gd` — `class_name Particles extends Node2D`.
   One method the game calls: `burst(pos: Vector2, color: Color,
   count: int, speed: float, lifetime: float, gravity: float) -> void`.
   Each burst is a fresh `CPUParticles2D` (one_shot, explosiveness 1,
   emission_shape sphere radius 6, direction spread 180, initial
   velocity = speed, gravity = (0, gravity), scale 1.0) using a 4x4
   white `ImageTexture` generated once in `_ready()` and tinted by
   the burst colour. The burst frees itself at lifetime + 0.1s
   (timer, not a guess). No texture asset file, no new import.
2. Main creates the Particles node in `_ready()` (same pattern as
   the tutorial marker) and adds it to `_world_root` ($World), so
   bursts sit in world space and shake WITH the world (a death burst
   stays on the player during the shake). `z_index = 10` (above
   tiles, shards, chasers; below the HUD, which is a sibling).
3. Burst call sites in Main (exact — no other call sites):
   - `_on_world_changed` → shift burst at the player position, world
     colour: Overworld gold (1.0, 0.847, 0.302), Underworld violet
     (0.68, 0.48, 1.0), Void amber (1.0, 0.72, 0.0). 14 / 120 / 0.45 / 0.
   - `_on_shard_collected` → shard burst at the shard position,
     shard colour (same per-world sets). 10 / 90 / 0.40 / 0.
   - `_on_death` → death burst at the player position, crash red
     (1.0, 0.25, 0.35). 18 / 160 / 0.55 / 260. Fires for phase crash,
     caught, AND fall deaths (all three go through `_on_death`).
   - `_on_checkpoint_reached` → checkpoint burst at the checkpoint
     position (`_world.get_checkpoint_position()`), gold. 8 / 70 /
     0.40 / 0.
   - `_on_gate_entered` (win) → win burst at the gate position
     (`_world.get_gate_tile()` converted to world coords — the Rift
     Gate node position), gold. 26 / 140 / 0.70 / 120.
4. Performance bound: worst realistic overlap is shift + shard +
   death in one second = 14 + 10 + 18 = 42 particles alive; the cap
   the battery asserts is <= 120 alive at any sampled frame. This is
   trivially inside 60fps on desktop and 30fps+ on phone.
5. Particles NEVER affect gameplay: no collision, no input, no
   state. If `Particles` fails to build (e.g. headless without a
   rendering server — it must not), the game still boots and plays;
   the battery asserts bursts spawn in the headless run, which is
   the proof the code path works without a GPU.

### 3.2 Screen shake (NEW — phase crash, caught, win only)
6. No Camera2D exists in the project (the level is viewport-sized,
   960x544 vs a 960x540 viewport — nothing scrolls), so the shake
   moves the world: Main owns `_shake_time: float` and
   `_shake_strength: float`, applied in `_process` (PLAY state only)
   as a random offset on `_world_root.position` within
   +/- strength on both axes, strength decaying linearly to 0 over
   the duration. When `_shake_time` hits 0, `_world_root.position`
   is set back to exactly `Vector2.ZERO`.
7. Triggers (exact — no other call sites):
   - `_on_phase_crash` → strength 8, duration 0.35s.
   - `_on_chaser_caught` → strength 6, duration 0.30s.
   - `_on_win` → strength 3, duration 0.40s (celebratory, small).
   - SHIFT does NOT shake. A shake never stacks: a new trigger
     replaces the current one (max strength wins — do not add).
8. Safety: `_set_state` resets `_world_root.position` to ZERO on
   every state change (TITLE / PLAY / WIN), and `_toggle_pause`
   resets it when pausing, so the world can never sit offset on the
   title screen, the win screen, or after a pause. The HUD is a
   sibling of $World, never a child — it does not move. The
   tutorial marker is a child of $World and shakes with it (fine).
9. The death freeze (0.4s, M1) and the shake overlap by design: the
   shake starts at the death, the freeze holds the frame, the shake
   decays during the respawn. The 0.4s freeze is UNCHANGED.

### 3.3 World-crossfade background (NEW — the M3 "world-crossfade")
10. Today the background is only the project's clear colour (sky
    blue, `project.godot` `default_clear_color`), which never
    changes — shifting to the Underworld changes the tiles but the
    sky stays bright. M3 adds a real background: a `Background`
    `ColorRect` node (960x540, `mouse_filter` ignore, `z_index`
    -3 — behind VoidLayer's -2) as the FIRST child of `World` in
    level_1/2/3/4.tscn.
11. `WorldManager` owns it: `@export var background_path:
    NodePath = NodePath("../Background")`, found in `_ready()` with
    `get_node_or_null`. On every shift AND on `reset_level()` /
    `reset_after_death()`, the background colour tweens to the
    active world's colour over `CROSSFADE_TIME` 0.25s, on the SAME
    parallel tween as the layer crossfade (`_fade_tween`), so the
    sky and the tiles arrive together. Colours (§2): Overworld sky
    (0.31, 0.69, 0.91), Underworld deep violet (0.16, 0.08, 0.32),
    Void near-black (0.04, 0.03, 0.06).
12. The project clear colour stays sky blue as the fallback behind
    the rect (it shows only if the rect is missing — the battery
    asserts the rect exists in every level scene). The layer
    crossfade (0.25s, ghost 35%) is UNCHANGED; this section only
    adds the sky to it.

### 3.4 Checkpoint pass-over triggering (FIX — the Q12–Q22 design note)
13. The defect (recorded 2026-11-11, checkpoint file): checkpoints
    trigger only on exact tile equality (`tile == _checkpoints[i]`
    in `WorldManager._process`), so a player can JUMP OVER [22,13]
    on Level 2 and never trigger it — then a death respawns them at
    the spawn instead of the checkpoint they visibly passed.
    DECISION (taken in this spec; Detreck can veto at phone
    verdict): fix it in M3 with pass-over triggering.
14. New rule, same loop, same one-way semantics (index only
    advances, `break` after the first trigger):
    `if tile.x >= _checkpoints[i].x and absi(tile.y -
    _checkpoints[i].y) <= 1:` — trigger. All shipped checkpoints
    sit on row 13; a player jumping over one is at row 12
    (|12-13| = 1) for at least one `_process` frame, so the jump
    can no longer skip it. Walking through triggers exactly as
    before. A checkpoint is never placed under a platform path in
    shipped levels, so the row-11 platform case (|11-13| = 2, no
    trigger) never arises — recorded here so a future level
    designer does not rediscover it.
15. Nothing else about checkpoints changes: spawn is always
    `checkpoints[0]`; death respawns at the CURRENT checkpoint and
    resets the world to the Overworld with a full meter (M1 rule,
    Q17 fix kept); `checkpoint_reached` still emits once per
    checkpoint per run; Main still toasts "CHECKPOINT!".

### 3.5 Level 4 — "The Rift Gate" (NEW, everything combined)
16. The finale. Three worlds (the level HAS a void grid, so the
    cycle is Overworld -> Underworld -> Void -> Overworld). Par
    120s. 9 shards (3 per world). NO mid checkpoint — death
    respawns at the spawn [2,13]. Both chaser types. One timed
    gate. One Overworld moving platform. One Void float platform.
    Full layout in §7 (solver-verified — win AND win+all-shards
    both reachable; L1–L3 re-checked as controls).
17. The intended route (the battery proves this exact path in Q27):
    spawn [2,13] → jump the 3-wide gap at x=7-9 → walk to the wall
    at x=15 → SHIFT to the Void (the gate opens, window 3.0s) and
    walk the Void floor through the gate corridor → jump from the
    Overworld floor at x=17 onto the Overworld platform as it
    passes [16,12] (or jump from the Void floor and SHIFT mid-air
    onto it) → ride to x=21, step off onto the Overworld floor at
    x=23-24 → jump the 3-wide pit at x=25-27 → land the gate
    island x=28-29 → Rift Gate at [28,13] (Overworld only).
18. What each mechanic is FOR in L4 (so the battery tests the right
    thing, and so a "skip" is a design fact, not an accident):
    - Timed gate: REQUIRED for the finish (the wall at x=15 is
      4 tiles tall counting the gate — unjumpable in OW/UW; only
      the Void passes it).
    - Overworld moving platform: REQUIRED for the finish. The
      Underworld bridge ends at x=16 (it does NOT run under the
      platform pit at x=17-23), so the v1 bypass — jump-shifting
      from the UW bridge straight onto the OW floor at x=23 — is
      closed. The solver caught the bypass; the grid was changed
      for it (§7 note). CORRECTION 2026-11-12: the pit is 7 wide
      (x=17-23), not 5 — the shipped 5-wide pit was jumpable in
      the live engine (~183 px real jump range, §2), so the battery
      proved the platform was not load-bearing; the grid was
      widened and the UW bridge / Void floor both end at x=16.
    - Void float platform: REQUIRED for Gold, not for Bronze. Its
      shard [24,10] is reachable only from the platform (jump from
      it) or a mid-air Void shift while jumping the end pit. The
      finish itself needs only the 3-wide end jump. This is
      deliberate: the platform is the completionist route, the
      jump is the finish route.
    - Crossing chaser: hunts across all three worlds (wake_x 20 —
      it wakes as the player reaches the platform pit). Regular
      chaser: wakes on first Underworld entry, as in M1.
    - No checkpoints: one mistake anywhere sends the player back
      to the spawn. That is the finale's difficulty — stated here
      so nobody "fixes" it as a bug.
19. Meter constraint (same pattern as L3's Q14 note — the battery
    must prove the early jump-off, not a full ride): the Void lasts
    4.0s of continuous time (100 / 25.0). The float ride
    [22,12] -> [27,12] is 160 px at 40 px/s = 4.0s one way, plus
    boarding time — a full ride does NOT fit in one Void visit.
    The intended Void-shard path is: board at x=22-23 with a full
    meter, ride to x=24, jump for the [24,10] shard, jump-shift to
    the Overworld and land the island x=28-29 before the meter
    empties. If the meter empties mid-ride, the forced shift drops
    the player into the Overworld over the end pit — a fall death.
    That is the risk, and it is the point.
20. `level_4.tscn` mirrors `level_3.tscn` exactly (same node names
    the Main code expects: `World/Chasers`, `World/Platforms`,
    `World/Gates`, `World/Shards`, `World/Gate`, `World/Player`,
    `UI`, `TouchControls`): WorldManager `level_index = 3`; three
    TileMapLayers (VoidLayer z -2); Background (z -3, §3.3); 9
    shard instances at the §7 positions; RegularChaser at [12,13]
    (400, 432); CrossingChaser at [24,13] (784, 432) with
    `crossing = true`, `cross_worlds = ["overworld", "underworld",
    "void"]`, `wake_x = 20`; OW platform at (528, 400),
    waypoints [Vector2(16,12), Vector2(21,12)], speed 40,
    wait_time 0.5; Void float platform at (720, 400), waypoints
    [Vector2(22,12), Vector2(27,12)], speed 40, wait_time 0.5,
    float_bob 8.0; TimedGateVoid at (496, 416), open_world "void",
    window 3.0; Gate at (912, 432); Player at (80, 432).

### 3.6 Save + level select + NEXT for 4 levels
21. `save_manager.gd`: `LAST_LEVEL` 3 -> 4; `_KNOWN_LEVELS` gains
    `"level_4"`; the defaults gain `"level_4": {"time": 0.0,
    "shards": 0, "deaths": 0}` in `bests` and `"level_4": ""` in
    `ranks`. `get_unlocked_level` / `set_unlocked_level` clamp to
    [1, 4] via the existing `LAST_LEVEL` constant — no other clamp
    change. Migration is additive (same pattern as M2 §3.10): old
    saves load, missing `level_4` keys are filled from defaults by
    `_ensure_shape()`, the repair is persisted, `unlocked_level`
    is preserved. Filename UNCHANGED, SAVE_VERSION stays 1.
22. `main.gd` bounds: `_on_next_pressed` `selected_level < 3` ->
    `< 4`; `_save_best_for_level` unlock `selected_level < 3` ->
    `< 4` (winning L3 unlocks L4; winning L4 unlocks nothing
    further); `_build_level_select` `range(1, 4)` -> `range(1, 5)`.
    NEXT on a Level 4 win shows "All levels cleared!" (the existing
    `_next_note_label` pattern, previously the Level 3 behaviour).
23. `hud.gd` + `hud.tscn`: add `LevelButton_4` + `LevelInfo_4`
    nodes (same layout row as 1–3); the `_ready` level-button loop
    `range(1, 4)` -> `range(1, 5)`; `show_title` `range(3)` ->
    `range(4)`. The mission loop stays `range(1, 4)` (3 missions).
    A level with index > `unlocked_level` is dimmed, shows LOCKED,
    and is not pressable (existing `_apply_level_row` behaviour —
    it already reads the entry, so the 4th row just works).
24. Ranks for Level 4 use the existing rule unchanged: Bronze =
    finish; Silver = finish + all 9 shards; Gold = finish + all 9
    shards + time strictly under par (120.0s — par itself is NOT
    Gold). The win screen shows the rank (existing `show_win`).

### 3.7 Tutorial (UNCHANGED)
25. The 3-step success-gated tutorial runs on Level 1, first play
    only, exactly as in M1/M2. Level 4 has NO tutorial — it teaches
    by layout (every mechanic in it was taught in Levels 1–3).
    Main's tutorial code only runs when `selected_level == 1`
    (existing guard).

### 3.8 Missions (UNCHANGED)
26. The 3 fixed launch missions stay fixed (M2 §3.11 decision
    kept): Shadow Collector (5 Underworld shards cumulative),
    Clean Run (Level 2, 0 phase crashes), Beat the Clock (Level 1
    under 60.0s). M3 adds NO Level 4 mission and NO mission
    rotation — see the cut list (§6). The Shadow Collector total
    stays 5: L4 adds 3 Underworld shards, so the game now has 8
    Underworld shards total and the mission still completes on the
    5th — the mission counts cumulative collection, not the total.
    (L4's Underworld shards are [10,12], [16,12], [28,12].)

### 3.9 Audio (UNCHANGED — no new SFX)
27. M3 adds no audio work. The 9 existing SFX cover every M3
    event: shift burst → "shift" whoosh; shard burst → "shard"
    chime; death burst + shake → "crash" / "hiss" (existing
    `_on_death` mapping); checkpoint burst → no new SFX (the
    "CHECKPOINT!" toast is the feedback — adding a chime would be
    a 10th SFX for one toast; cut); win burst → "fanfare". The
    three music loops and the 0.25s crossfade are unchanged. If the
    build step finds a call site with no SFX, it reuses the nearest
    existing one and says so — it does not invent a new SFX name.

### 3.10 Blender key art (GATED — Detreck's verdict, see header)
28. The art exists and is verified (`art/key-art-1920x1080.png`,
    `art/key-art-640x360.png`, `art/ART-NOTES.md` — Wren mid-shift,
    split world, Rift Gate, Void moon, gold title; fix round done
    2026-11-11: gate swirl reads as a portal, lantern reads lit).
    M3's key-art work is WIRING, not re-rendering: no new Blender
    render is in scope unless Detreck asks for one.
29. IF he approves (verdict in the checkpoint / daily log — the
    build step reads it, it does not guess): (a) `hud.tscn` gains
    a `TitleArt` TextureRect (960x540, stretch SCALE, behind the
    title labels, above the Backdrop) loading
    `res://art/key-art-1920x1080.png`, plus a dark overlay
    ColorRect at 0.35 alpha between the art and the text so the
    title stays readable; `hud.gd` shows the art only on the title
    screen (hidden in play/win, same visibility pattern as the
    Backdrop). (b) The itch DRAFT cover is swapped to
    `art/key-art-640x360.png` as part of the build step's itch
    DRAFT update (browser task, DRAFT ONLY, never publish).
    (c) The export grows by ~2.1 MB (the png) — acceptable; the
    build step runs `--import` so the png is imported before
    export. ASCII-only does not apply to the binary art file.
30. If he has NOT approved: P2 skips this whole section, the title
    stays exactly as in M2, the itch cover stays the title-screen
    render, and the build log records "key art: pending verdict".
    The battery Q32 asserts whichever branch the verdict says.

### 3.11 Version stamp
31. `VERSION` file: `"0.3.0"`. `CHANGELOG.md` (new, project root)
    gets a first entry: version, date, one line per M3 item
    (particles, shake, background lerp, checkpoint pass-over,
    Level 4, key art if approved). M1/M2 shipped with VERSION
    still at "0.0.1" — that is the honest record, and M3 is the
    first stamped version. The battery asserts the VERSION file
    content and that CHANGELOG.md exists with an M3 entry.

## §4 — Screens

- **Title:** SHIFTWORLDS, "One button flips the world.", big gold
  PLAY button, mute button, best-time line (M1 kept) PLUS: FOUR
  level buttons (LEVEL 1/2/3/4) each showing best time / shards /
  rank and a lock mark when locked; three mission lines with DONE
  / -- status. Key art behind the title ONLY if approved (§3.10).
  Selecting a level starts it immediately (one tap -> live play).
- **HUD:** meter bar top centre (gold / violet / deep amber per
  world + word OVERWORLD / UNDERWORLD / VOID), shards top left
  (0/9 in L4), timer top right, mute + pause (M1 kept). Timed-gate
  countdown pips over the gate (existing). Mission-complete toasts
  reuse `show_toast`. The HUD never shakes (§3.2).
- **Win:** "LEVEL CLEARED!" + time / par / shards / deaths / best
  + `"RANK: <BRONZE|SILVER|GOLD>"` + `"NEW BEST RANK!"` when the
  stored rank improved + REPLAY + NEXT (loads the next level, or
  "All levels cleared!" on Level 4). Win burst + small shake.
- **Lose (death):** unchanged from M1/M2 — instant respawn at the
  current checkpoint (spawn on L4 — no mid checkpoint) with
  "PHASE CRASH!" / "CAUGHT!" / "WHOOSH!" toast + death counter +1
  + death burst + shake. Deaths never block progress.
- **Checkpoint:** toast "CHECKPOINT!" + gold burst on reaching a
  mid-level checkpoint (pass-over rule, §3.4). No checkpoint toast
  on Level 4 (there is no mid checkpoint to reach).

## §5 — Verification (Q23–Q32 + full regression)

New smoke suite `tests/m3_smoke.gd` (juice in isolation) + battery
`tests/q23_q32_battery.gd` (same harness pattern as M1/M2: Godot
headless run + scripted scene checks through the REAL boot, real
title buttons, real Input actions, real scene reloads; web export
checked in headless Chromium). Each Q states exactly what to assert.
Q0–Q11 (M1) and Q12–Q22 (M2) must still pass — run the M1 battery,
then the Q12–Q22 battery, then Q23–Q32. The full regression total is
730 + the new checks; the battery prints its total and the parent
records it — 0 FAIL is the bar, the exact new count is recorded at
build time, not frozen here.

- Q23 Particles: a shift spawns a burst at the player (node count
  rises, tint = the world colour, gone within 2s); a shard collect
  spawns a 10-particle burst at the shard; a death spawns an
  18-particle burst; a checkpoint spawns an 8-particle gold burst;
  a win spawns a 26-particle gold burst at the gate; at no sampled
  frame are more than 120 particles alive; a burst never blocks
  input (SHIFT still works in the same frame a burst spawns).
- Q24 Screen shake: a phase crash moves $World (max |offset| in
  (0, 8.5] px) and the offset returns to exactly (0,0) within
  0.5s; a chaser catch shakes at most 6 px; a win shakes at most
  3 px; three SHIFTs in a row move $World by exactly 0 px; the HUD
  (a PlayBar child position sampled before/after) does not move
  during any shake; pausing mid-shake resets the offset to (0,0).
- Q25 Background crossfade: after shifting to the Underworld, the
  Background colour is within 0.02 of deep violet (0.16, 0.08,
  0.32) within 0.3s; after shifting to the Void, within 0.02 of
  near-black (0.04, 0.03, 0.06); after reset, sky (0.31, 0.69,
  0.91); the layer crossfade is still 0.25s and inactive layers
  still ghost at 35%; the Background node exists in all four level
  scenes (z_index -3, first child of World).
- Q26 Checkpoint pass-over: on Level 2, jumping OVER [22,13]
  (a jump whose arc passes the checkpoint tile without landing on
  it) triggers CHECKPOINT — the toast fires and a death afterwards
  respawns at [22,13], not at the spawn; walking through [22,13]
  still triggers (old behaviour kept); Level 3's [17,13] behaves
  the same; Level 1 (only checkpoint = spawn) is unchanged.
- Q27 Level 4 win path: the intended route wins L4 — gap jump,
  Void gate pass, Overworld platform ride from x=16 to x=21, step
  off at x=23-24, end jump over the 3-wide pit, Rift Gate in the
  Overworld. The Overworld platform is load-bearing: with the
  platform node removed (test-only), the same route dies in the
  pit and the win becomes unreachable — the v1 UW-bridge bypass
  is closed. The Void shard [24,10] is collectible: board the
  float platform, ride to x=24, jump for it, jump-shift to the
  Overworld and land the island before the 4.0s Void meter
  empties (a full 4.0s+ ride is NOT the path — same pattern as
  L3's Q14 note).
- Q28 Level 4 shards + ranks: 9 shards exist (3/3/3 by world) and
  all 9 are collectible in one run; finish alone -> Bronze;
  finish + all 9 shards -> Silver; finish + all 9 + time strictly
  under 120.0s -> Gold; time exactly 120.0s is NOT Gold; the win
  screen shows the rank; a worse run never lowers the stored rank.
- Q29 Level 4 no-checkpoint rule: a death anywhere on L4 respawns
  at the spawn [2,13] (the run's checkpoint never advances past
  index 0); deaths increment the counter; the timer keeps running
  after respawn (no fresh timer — only REPLAY resets it).
- Q30 Level select + NEXT for 4 levels: the title shows 4 level
  buttons with correct lock states (L4 locked until L3 is won, L3
  locked until L2 is won); a locked L4 button cannot start its
  level; NEXT on a Level 3 win loads Level 4; NEXT on a Level 4
  win shows "All levels cleared!"; REPLAY on L4 reloads L4 with a
  fresh timer (elapsed 0.0); winning L3 sets `unlocked_level` to 4.
- Q31 Save migration to 4 levels: write an M2-shape save by hand
  (no `level_4` keys, `unlocked_level` 3, legacy `best` set) ->
  boot succeeds with zero errors; `bests`/`ranks` gain `level_4`
  defaults; `unlocked_level` is preserved at 3; winning L3
  unlocks L4; then corrupt the save (garbage bytes) -> boot still
  succeeds, defaults applied, repair persisted (Q9/Q22 re-run).
- Q32 Key art (gated — asserts the branch the verdict says):
  IF Detreck approved, the title screen shows the key art
  (TitleArt visible, texture = the 1920x1080 render) and the itch
  DRAFT cover is the 640x360 render; if NOT approved, TitleArt
  does not exist / is hidden, the title is byte-identical to M2,
  and the build log records "key art: pending verdict". Either
  way, no unapproved art ships — the battery fails if art is
  wired without a recorded approval.
- Q33 (re-run, not new): zero console errors in the web export;
  60fps desktop headless; restart <1s; REPLAY works per level
  (L1, L2, L3, L4); the export .pck stays under 5 MB (the key art
  adds ~2.1 MB only when approved).

**Phone verdict (Detreck) is the gate — headless green is not done.**
M3 ships to his phone as an itch draft update once Q23–Q32 pass.

## §6 — FreeBuff runs + cut list

Three sequential runs (same pattern as M2 §6). Verify on disk after
each run before the next (grep/mtime — never trust "saved"), then
write the Q23–Q32 battery on the box and run the full regression
(Q0–Q11 + Q12–Q22 + Q23–Q32), then web export + Chromium play check,
then the itch DRAFT update (DRAFT ONLY, never publish).

- M3-P0 (juice core): `particles.gd` + Main wiring (§3.1), screen
  shake (§3.2), Background node + WorldManager lerp (§3.3),
  checkpoint pass-over (§3.4), `tests/m3_smoke.gd`.
- M3-P1 (Level 4): `levels.json` L4 (§7), `level_4.tscn`,
  save extension (§3.6), HUD 4th button + Main bounds (§3.6),
  VERSION 0.3.0 + CHANGELOG.md (§3.11).
- M3-P2 (key art, GATED): §3.10 wiring IF Detreck approved — the
  prompt states the gate and the build step checks the verdict
  before sending; if not approved, P2 is skipped and recorded
  pending. `tests/q23_q32_battery.gd` is written on the box (same
  as the Q12–Q22 battery was), not by FreeBuff.

**M3 does NOT include (cut list — the wall, not a suggestion):**
Level 5+; new missions or a Level 4 mission; mission rotation;
currency shop; daily objectives; leaderboards; new chaser types
beyond the two that exist; any gravity change in the Void (§3.7
decision in M2 stands); new SFX (9 is the set); a separate
missions screen; multiplayer; paid anything (jam build is free);
a new Blender render (the key art is done — only the wiring is
in scope, and only if approved); any change to M1/M2 level grids
(L1–L3 are copied verbatim into the new levels.json).

## §7 — Appendix: exact Level 4 layout (solver-verified)

Grids are 30 wide x 17 tall, tile 32. `"#"` solid, `"."` empty.
Positions are TILE coords `[x, y]`, origin top-left.
Jump budget: max height 96.6 px (~3.0 tiles), max running range
163 px (~5.1 tiles). How the grid was checked: a grid solver
(`/tmp/l4_grid_check.py`, scratch, not shipped) runs a BFS over
(player tile, world, shards-collected) states with walk / jump
(dx <= 5 tiles, rise <= 3 tiles) / fall / shift-to-next-world
(phase-crash rule enforced: the centre tile must be empty in the
target world) / jump-shift (shift mid-air to land on a platform),
with moving platforms granting support along their whole path and
timed-gate tiles passable only in their open world. It re-checks
Levels 1–3 as controls: L1, L2 and L3 ALL PASS (win and
win+all-shards), which validates the solver model. Results: L4
PASSES both win and win+all-shards. The solver cannot check
platform TIMING (the platform must actually be there when the
player jumps) — that is Q27's job in the live battery, not the
solver's. One solver catch, fixed in the grid below: v1 let the
Underworld bridge run to x=22, which let the player jump-shift
from the bridge straight onto the Overworld floor at x=23 and
skip the moving platform entirely. The bridge now ends at x=17,
so the platform is load-bearing (§3.5 rule 18).

### Level 4 — "The Rift Gate" (par 120s, 9 shards)
- player_spawn [2, 13]; checkpoints [[2, 13]] (spawn ONLY — no mid
  checkpoint); gate [28, 13]; chaser_spawn [12, 13];
  crossing_chaser_spawn [24, 13], wake_x 20.
- Shards: [5, 12] overworld; [13, 12] overworld; [28, 12]
  overworld; [10, 12] underworld; [16, 12] underworld; [28, 12]
  underworld; [12, 12] void; [16, 10] void; [24, 10] void.
- Platforms: [{world "overworld", waypoints [[16, 12], [21, 12]],
  speed 40, wait 0.5, width 3}, {world "void", float true,
  waypoints [[22, 12], [27, 12]], speed 40, wait 0.5, width 3,
  bob 8}].
- Timed gates: [{tiles [[15, 12], [15, 13]], open_world "void",
  window 3.0}].
- Overworld rows 0-9: all `"."` (30 dots each).
  Rows 10, 11: `...............#.............#`
  (15 dots, `#` at x=15, 13 dots, `#` at x=29 — the wall around the gate
  AND a back wall at the level's right edge, see the note below).
  Rows 12, 13: `.............................#`
  (29 dots, `#` at x=29 — the back wall continues down to the island).
  Rows 12, 13: all `"."`.
  Rows 14, 15, 16: `#######...#######.......#...##`
  (7 solid, 3 gap at x=7-9, 7 solid, 7 pit at x=17-23, 1 solid at x=24,
  3 pit at x=25-27, 2 solid — the 3-wide gap is jumpable; the 7-wide pit
  is crossed on the Overworld platform; the 3-wide end pit is jumped
  onto the gate island).
- Underworld rows 0-9: all `"."`.
  Rows 10, 11: `...............#..............` (same wall at x=15).
  Rows 12, 13: all `"."`.
  Rows 14, 15, 16: `#################.......#...##`
  (17 solid x=0-16, 7 gap at x=17-23, 1 solid at x=24, 3 gap at x=25-27,
  2 solid — the bridge ends at x=16 ON PURPOSE: the gap under the
  platform pit is what makes the platform required. The v1 bypass
  (bridge to x=22) was fixed the same way; the 2026-11-12 correction
  also closed the jump itself — see the note below).
- Void rows 0-13: all `"."`.
  Rows 14, 15, 16: `..........#######.............`
  (10 dots, 7 solid x=10-16, 13 dots — the Void has floor ONLY under the
  gate corridor; entering the Void at x<10 or x>16 is a fall. The floor
  ends at x=16 ON PURPOSE: a Void floor running to x=19 would let the
  player jump-shift from its edge (640 px) onto the far floor and skip
  the platform. The end section is crossed on the float platform.)

CORRECTION 2026-11-12 (Q27 load-bearing FAIL, battery run 1): the grid
as first shipped had a 5-wide platform pit (x=18-22). The spec's
continuous-time jump budget (163 px) said it was unjumpable, but the
live battery proved a real jump covers ~183 px — a running jump from
the Overworld floor landed on the far floor at x=740, so the platform
was NOT load-bearing. The solver's tile-centre model (jump dx <= 5
tiles) cannot see this: a player jumps from a tile EDGE, not its
centre, and coyote time adds 22 px. The grid above is the corrected
one: the pit is 7 wide (224 px edge-to-edge) and every floor edge in
all three worlds ends at x=16 (544 px), so the farthest any jump can
reach is 544 + 22 (coyote) + 183 = 749 px, 19 px short of the far
floor at 768 px. The battery's Q27 load-bearing test (platform removed,
same route dies in the pit, never stands on the far floor) is the
empirical proof; a second variant covers the Void-floor jump-shift.
NOTE: a precise float-platform skill route (jump from the Overworld
floor, shift twice mid-air onto the Void float platform, ride it,
cut-jump to the island) still exists — it needs exact timing, a full
meter and a jump cut, so it is a speedrunner shortcut, not a trivial
bypass; the battery does not cover it.

CORRECTION 2026-11-12 (Q27 end-jump FAIL, battery run 2): the back wall
at x=29 (rows 10-13, Overworld only) is new. The far floor is only one
tile wide (x=24, 768-800 px) and a full jump covers ~183 px, so a jump
taken from the floor's right edge lands past the island (x > 960) and
falls off the level — the battery's scripted end jump died that way
twice (the step-off leaves the player at tile x=25, balanced on the
floor's corner, and the jump from there overshoots). The wall catches
the overshoot: the player hits it mid-air and drops onto the island.
Any full jump from the far floor now lands on the island; the wall does
not block the gate (the gate is at x=28, the player enters it before
reaching x=29) and it touches no other mechanic.

### Levels 1–3 — unchanged (copied verbatim into the new levels.json)
- L1: par 60s, 3 shards, checkpoints [[2, 13]], gate [28, 13],
  chaser [16, 13]. Grids exactly as on disk in `data/levels.json`
  today.
- L2: par 75s, 5 shards, checkpoints [[2, 13], [22, 13]], gate
  [28, 13], chaser [14, 13], crossing [24, 13] wake_x 21,
  OW platform [14, 12] -> [21, 12]. Grids exactly as on disk.
- L3: par 90s, 7 shards, checkpoints [[2, 13], [17, 13]], gate
  [28, 13], chaser [12, 13], crossing [23, 13] wake_x 20,
  Void float platform [20, 12] -> [27, 12] bob 8, timed gate
  [[15, 12], [15, 13]] open_world "void". Grids exactly as on
  disk.
