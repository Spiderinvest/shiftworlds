# SHIFTWORLDS — Phase 4 Spec: M4 (three catch-up days)

**Goal:** Three days' worth of new features on the Game Off 2026 entry,
built as extensions of the existing systems only (world-flip, meter,
shards, chasers, missions, ranks, levels 1–4). M1+M2+M3+UI are done
(v0.3.1, full regression 1151/1151 green, itch DRAFT live). M4 ships
as **VERSION 0.4.0**.

**Order:** Detreck, 2026-11-15 ~15:23 EST — "since you missed three days
worth of features I need you to add three days worth of features."
The Nov 13–15 quiet days were the gated submission steps (his GitHub
repo + phone verdict + key-art verdict), not stalled build work — the
features below are the catch-up, not a repair.

**Relation to the M4 DRAFT** (`docs/PHASE-4-SPEC-M4-DRAFT.md`, written
2026-11-15 ~16:30 EST, awaiting his tap): that draft proposed key-art
wiring (Day 1), mission rotation + Level 4 mission (Day 2), and Lantern
Rank cosmetics (Day 3). This spec KEEPS its Day 2 + Day 3 (merged into
Day 3 here) and REPLACES its Day 1: key-art wiring is gated on
Detreck's verdict (M3 spec §3.10 — "nothing ships until he approves"),
and no verdict exists, so it cannot be a build day. Level 5 + new
mechanics take its place, per the build order's named directions.
Lantern cosmetics land on Day 3 (auto-equip, no new UI screen).

**Engine:** Godot 4.7, GDScript only. Web export target. Project at
`~/workspace/game-ideas/game-off-2026/`.
**Godot binary for verification:** `~/workspace/infinite-living-world/toolchain/godot`.
**Authority:** This spec is the authority. `GDD.md` is the design; this
file is the build contract. Build steps verify on disk after every
change (grep/mtime — never trust "saved"), then run the batteries.

**Frozen numbers (carry over unchanged):** viewport 960x540, tile/sprite
32x32, move 220 px/s, jump -520, gravity 1400, coyote 0.1s, jump buffer
0.1s, meter max 100, drain 12.5/s Underworld, 25.0/s Void, refill 25/s
Overworld, crossfade 0.25s, ghost 35%, chaser 60 px/s, linger 3.0s,
catch cooldown 0.6s, death freeze 0.4s, pars L1 60 / L2 75 / L3 90 /
L4 120, platform speed 40 px/s, dwell 0.5s, bob +/-8 px, gate window
3.0s, crossing interval 6.0s, telegraph 1.0s. Jump budget (measured):
real jump ~183 px, coyote jump ~205 px past an edge; pit unjumpable
only if edge-to-edge gap exceeds ~205 px (L4's 7-wide pit = 224 px).

## §1 — The three days

### Day 1 — Level 5 "The Long Night" (content day)
A fifth level, built exactly on the M3-P1 (Level 4) pattern: new grid
in `data/levels.json`, new `scenes/level_5.tscn` mirroring
`level_4.tscn`, save/HUD/Main extended from 4 levels to 5.
- **Level 5:** par **150s**, 9 shards (3 Overworld / 3 Underworld /
  3 Void), spawn [2,13], checkpoints **[[2,13],[24,13]]** (one mid
  checkpoint on the far floor — L5 is longer than L4, so it earns
  one), gate [28,13], regular chaser [10,13], crossing chaser
  [22,13] wake_x 18, timed gate tiles [[15,12],[15,13]] open_world
  "void" window 3.0, Overworld moving platform [16,12]->[21,12],
  Void float platform [22,12]->[27,12] bob 8.
- **Grid sketch (30x17, tile 32; Day 1 finalises it with the solver):**
  Overworld floor x=0-6, **5-wide gap x=7-11** (jumpable with a
  running jump: 160 px edge-to-edge vs ~183 px real range + coyote),
  floor x=12-16, wall at x=15 rows 10-13 (4 tall, timed gate in it),
  **platform pit x=17-23 (7 wide, platform-required — same 224 px
  rule as L4)**, far floor x=24, end pit x=25-27, gate island
  x=28-29 + back wall x=29 rows 10-13 (catches jump overshoot, as
  in L4). Underworld: floor x=0-16, gap x=17-23, floor x=24, gap
  x=25-27, island x=28-29 (bridge ends at x=16 ON PURPOSE, as in
  L4). Void: floor ONLY x=10-16 (gate corridor).
- **Shards:** Overworld [5,12], [19,11] (above the platform path —
  grabbed while riding), [28,12]; Underworld [9,12], [14,12],
  [28,12]; Void [12,12], [16,10], [24,10].
- **Intended route:** spawn → running jump the 5-wide gap → walk to
  the wall at x=15 → SHIFT to Void, walk the corridor through the
  timed gate → board the Overworld platform at [16,12], ride to
  x=21, step off at x=24 (mid checkpoint) → jump the 3-wide end
  pit → gate island → Rift Gate (Overworld only).
- **Code changes (exact):**
  - `data/levels.json`: append the L5 object to the `levels` array
    (L1–L4 verbatim).
  - `scenes/level_5.tscn`: NEW, mirrors `level_4.tscn` (same node
    names: `World/Chasers`, `World/Platforms`, `World/Gates`,
    `World/Shards`, `World/Gate`, `World/Player`, `UI`,
    `TouchControls`); WorldManager `level_index = 4`; 9 shard
    instances at the positions above; RegularChaser [10,13];
    CrossingChaser [22,13] `crossing=true`,
    `cross_worlds=["overworld","underworld","void"]`, `wake_x=18`;
    OW platform (528,400) waypoints [Vector2(16,12),
    Vector2(21,12)] speed 40 wait 0.5; Void float platform
    (720,400) waypoints [Vector2(22,12), Vector2(27,12)] speed 40
    wait 0.5 float_bob 8.0; TimedGateVoid (496,416) open_world
    "void" window 3.0; Gate (912,432); Player (80,432).
  - `scripts/save_manager.gd`: `LAST_LEVEL` 4 -> 5; `_KNOWN_LEVELS`
    gains `"level_5"`; defaults gain `"level_5": {"time": 0.0,
    "shards": 0, "deaths": 0}` in `bests` and `"level_5": ""` in
    `ranks`. Migration additive (same pattern as M3 §3.6): old
    saves load, missing `level_5` keys filled by `_ensure_shape()`,
    repair persisted. Filename UNCHANGED, SAVE_VERSION stays 1.
  - `scripts/level_loader.gd`: clamp `1, 4` -> `1, 5`.
  - `scripts/main.gd`: `_on_next_pressed` `selected_level < 4` ->
    `< 5`; `_save_best_for_level` unlock `< 4` -> `< 5` (winning
    L4 unlocks L5; winning L5 unlocks nothing further);
    `_build_level_select` `range(1, 5)` -> `range(1, 6)`. NEXT on
    a Level 5 win shows "All levels cleared!" (existing
    `_next_note_label` pattern).
  - `scripts/hud.gd`: level-button loop `range(1, 5)` ->
    `range(1, 6)`; `show_title` `range(4)` -> `range(5)`.
    `_emit_level_selected` clamp `0, 3` -> `0, 4`.
  - `scenes/hud.tscn`: add `LevelButton_5` + `LevelInfo_5`. The
    row is 720 wide with 4 buttons at 160 + 20 gap — five do not
    fit. Shrink ALL FIVE buttons to 128 wide, 16 gap: button x
    offsets 10, 154, 298, 442, 586 (right edges 138, 282, 426,
    570, 714); info labels same x, width 128. Keep the existing
    y offsets, fonts, and styles; only the geometry changes.
  - `VERSION`: `"0.4.0"`. `CHANGELOG.md`: new entry (Level 5 +
    the Day 2/3 lines get appended by their days).
- **Solver:** rewrite the M3 grid solver (the `/tmp` copy is gone)
  at `docs/tools/l5_grid_check.py` (kept in the project, excluded
  from export by `docs/*`). Same BFS model as M3 §7 (player tile,
  world, shards-collected; walk / jump dx<=5, rise<=3 / fall /
  shift with phase-crash rule / jump-shift; platforms grant support
  along their path; timed-gate tiles passable only in their open
  world). Must prove L5 win AND win+all-shards, and re-check L1–L4
  as controls. The solver cannot check platform TIMING — that is
  Q34's job in the live battery.
- **Verification (new battery `tests/m4_day1_battery.gd`, Q34–Q38,
  same harness pattern as `q23_q32_battery.gd`):**
  - Q34 Level 5 win path: the intended route wins L5 — 5-wide gap
    jump, Void gate pass, Overworld platform ride x=16->21, step
    off at x=24, end jump, Rift Gate in the Overworld. The
    Overworld platform is load-bearing: with the platform node
    removed (test-only), the same route dies in the pit.
  - Q35 Level 5 shards + ranks: 9 shards exist (3/3/3) and all 9
    are collectible in one run; finish alone -> Bronze; finish +
    all 9 -> Silver; finish + all 9 + under 150.0s -> Gold; exactly
    150.0s is NOT Gold; win screen shows the rank; a worse run
    never lowers the stored rank.
  - Q36 Level 5 checkpoint rule: the mid checkpoint [24,13]
    triggers on pass-over (same rule as M3 §3.4); a death after it
    respawns at [24,13]; a death before it respawns at spawn.
  - Q37 Level select + NEXT for 5 levels: title shows 5 level
    buttons with correct lock states (L5 locked until L4 won);
    a locked L5 button cannot start its level; NEXT on a Level 4
    win loads Level 5; NEXT on a Level 5 win shows "All levels
    cleared!"; REPLAY on L5 reloads L5 with a fresh timer;
    winning L4 sets `unlocked_level` to 5.
  - Q38 Save migration to 5 levels: write an M3-shape save by hand
    (no `level_5` keys, `unlocked_level` 4) -> boot succeeds with
    zero errors; `bests`/`ranks` gain `level_5` defaults;
    `unlocked_level` preserved at 4; winning L4 unlocks L5; then
    corrupt the save (garbage bytes) -> boot still succeeds,
    defaults applied, repair persisted.
  - **Update in place (version-sensitive, do NOT duplicate):**
    `tests/q23_q32_battery.gd` Q30 (NEXT L4 now loads L5; NEXT L5
    shows "All levels cleared!") and Q31 (migration to 5 levels),
    plus `tests/m3_p1_smoke.gd` (`LAST_LEVEL == 4` -> 5,
    `_KNOWN_LEVELS` gains `level_5`, `level_5` bests/ranks
    round-trips, unlock clamp to 5, migration gains `level_5`).
  - Full regression (Q0–Q11 + Q12–Q22 + Q23–Q32 updated + Q34–Q38)
    must be 0 FAIL. Baseline before M4: 1151/1151.

### Day 2 — Rift Spikes + Lantern Shards (new mechanics, debut in L5)
Two small mechanics, both debuting on Level 5 (L1–L4 untouched).
- **Rift Spikes** (NEW hazard): a spike cluster that is deadly ONLY
  in its own world — ghosted and harmless in the other two, exactly
  like a shard's active/ghost rule.
  - `scripts/rift_spike.gd` — `class_name RiftSpike extends
    Area2D`, mirroring `shard.gd`'s structure: `@export var world:
    String = "overworld"`, `set_active(value)` (monitoring +
    ghost modulate 35% when inactive, `_check_overlap` on becoming
    active), code-drawn 32x32 spike texture (3 triangles, world
    colour: gold Overworld / violet Underworld / amber Void, dark
    base). Signal `hit` on player overlap while active.
  - `scenes/rift_spike.tscn` — NEW, mirrors `scenes/shard.tscn`
    (Area2D + script, no children needed — texture built in code).
  - `scripts/main.gd`: collect spikes from a `World/Spikes`
    container in `_ready()` (same pattern as `_shards_root`);
    connect each `hit` to `_on_spike_hit()` -> shake 6 / 0.30s
    (same as a chaser catch) + `_on_death("spikes")`. Death reason
    `"spikes"`: toast `"SPIKED!"` (extend `_toast_for`), death
    flash text `"SPIKED!"` (extend `hud.show_death`), SFX reuse
    `"crash"` (existing `_on_death` mapping: reason != "caught" ->
    "crash"). No new SFX. `world_changed` syncs spikes like
    shards: `spike.set_active(spike.world == active_world)` —
    Main's `_on_world_changed` shard loop extends to spikes.
  - `scenes/level_5.tscn`: add `World/Spikes` container + 3 spike
    instances, each on a required path so they force a decision
    (jump over, or shift around): Overworld spike at [13,12] (on
    the floor before the wall — jump it), Underworld spike at
    [12,12] (on the UW bridge — jump it or stay out of the dark),
    Void spike at [14,12] (on the Void corridor floor — jump it
    while the meter drains). Day 2 may move them ±1 tile if the
    solver/battery shows a placement is unfair; the rule is: every
    spike is jumpable over (gap of 1 tile, same as a 1-wide pit)
    and none sits where the player must stand still.
  - Spikes are NOT in L1–L4. No other level changes.
- **Lantern Shards** (NEW shard variant): a shard that refills the
  meter instead of counting toward the level total.
  - `scripts/shard.gd`: `@export var lantern: bool = false`.
    Lantern look: cyan body/core/rim (body (0.35,0.85,1.0), core
    (0.85,0.97,1.0), rim (0.10,0.35,0.55)) via the existing
    `_make_texture` world branch (add a `lantern` branch before
    the world branches). Bob/spin/ghost behaviour unchanged.
  - `scripts/world_manager.gd`: NEW public method
    `refill_meter(amount: float) -> void` — `meter =
    minf(meter + amount, METER_MAX)`, emits `meter_changed`.
    Amount frozen: **+40**.
  - `scripts/main.gd`: `_ready()` collects shards from
    `$World/Shards` as today, but splits them: lantern shards do
    NOT count in `_shards_total` and connect to
    `_on_lantern_collected(shard)`; normal shards keep the current
    `_on_shard_collected` path. `_on_lantern_collected`: refill
    meter +40 (`_world.refill_meter(40.0)`), toast `"LANTERN
    LIT!"`, SFX reuse `"shard"`, small cyan burst (10 / 90 /
    0.40 / 0, cyan (0.35,0.85,1.0)). NO save record, NO mission
    progress, NO shard-count increment, NO tutorial advance.
    The win screen's shard total is the normal-shard total (9 on
    L5) — lantern shards never inflate it.
  - `scenes/level_5.tscn`: 2 lantern shards, placed where meter
    management is tight: [17,11] (above the platform-pit start —
    grabbed while boarding the platform) and [26,11] (above the
    end pit — grabbed while jumping to the island). Both
    `world="overworld"`, `lantern=true`. Day 2 may move them ±1
    tile for fairness; they must be reachable without dying.
  - `CHANGELOG.md`: append the Day 2 lines (same 0.4.0 entry).
- **Solver re-run:** `docs/tools/l5_grid_check.py` gains a spike
  rule (spike tiles are lethal on the ground, jumpable over) and
  re-proves L5 win + win+all-shards with spikes placed. Lantern
  shards do not affect the solver (they are optional pickups).
- **Verification (new battery `tests/m4_day2_battery.gd`, Q39–Q43):**
  - Q39 Spike kills only in its world: standing on an Overworld
    spike tile in the Overworld kills (death reason "spikes",
    toast "SPIKED!"); the same tile in the Underworld/Void is
    harmless (ghosted, no death); a spike in an inactive world
    never kills even on overlap.
  - Q40 Spike death flow: death increments the counter, respawns
    at the current checkpoint, shake fires (world moves, returns
    to (0,0)), SFX "crash" path taken (no new SFX name).
  - Q41 Lantern shard refills meter: collecting one with meter
    below 100 raises it by exactly 40 (clamped at 100); toast
    "LANTERN LIT!"; the HUD shard count does NOT change; the save
    does NOT record it; Shadow Collector progress does NOT change.
  - Q42 Lantern shard does not count: finishing L5 with all 9
    normal shards + both lantern shards still ranks Silver/Gold
    by the 9-shard rule (not 11); the win screen shows "9 / 9".
  - Q43 L5 stays winnable with spikes + lanterns: the intended
    route (Q34) still wins; every spike is jumpable over (a jump
    from the tile before it clears it without dying).
  - Full regression (Q0–Q32 updated + Q34–Q43) 0 FAIL.

### Day 3 — Platinum rank + missions + lantern cosmetics + low-meter pulse
(Systems + juice day. Merges the M4 DRAFT's Day 2 + Day 3.)
- **Platinum rank** (NEW top rank): finish + all shards + under par
  + **0 deaths**.
  - `scripts/save_manager.gd`: `_KNOWN_RANK_VALUES` gains
    `"platinum"`; `_RANK_ORDER` gains `"platinum": 4`. No other
    save change (migration is a no-op: ranks already store
    strings, unknown values coerce to "").
  - `scripts/main.gd`: `_on_win` rank calc — after Gold is
    earned, if `_deaths == 0` the rank becomes `"platinum"`.
    `_save_best_for_level` uses the same rule (it duplicates the
    rank calc — update both places). Win screen shows "RANK:
    PLATINUM" via the existing label (uppercase). A worse run
    never lowers the stored rank (existing `_RANK_ORDER` guard,
    now with platinum on top).
  - HUD level rows already show the rank string uppercased — no
    HUD change for Platinum.
- **3 new missions** (total 6; the M4 DRAFT's Day 2, minus rotation
  — rotation is cut: the six fixed missions are the set):
  - `void_walker` — "Void Walker": collect 5 Void shards
    (cumulative, mirrors Shadow Collector; counts shard ids
    containing `"_void_"`, target 5).
  - `deathless_gate` — "Deathless Gate": finish Level 4 with 0
    deaths.
  - `gold_rush` — "Gold Rush": earn Gold (or better) on any level.
  - `scripts/missions.gd`: `MISSION_DEFS` gains the three (ids,
    names, descs above). `check_shard()` gains the Void Walker
    count (same pattern as Shadow Collector). `check_win()` gains
    an optional `deaths: int = 0` parameter (default keeps the
    existing 3-arg callers working — `m2_p2_smoke.gd` calls it
    with 3 args and must NOT be edited for this) and checks
    Deathless Gate (`level_id == "level_4" and deaths == 0`) and
    Gold Rush (reads `_save.get_rank(level_id)` after Main has
    saved the rank — Main calls `check_win` AFTER
    `_save_best_for_level()`; rank order >= gold counts).
    `get_status()` returns all six (it already loops over
    `MISSION_DEFS`). `save_manager` defaults: `missions` and
    `mission_progress` gain the three new ids (false / 0) —
    `_ensure_shape` fills them for old saves via `_fill_defaults`
    (same additive pattern as M3).
  - `scripts/main.gd`: `_on_win` passes `_deaths` to `check_win`
    (4-arg call). Nothing else changes.
  - `scripts/hud.gd` + `scenes/hud.tscn`: `MissionLine_4/5/6`
    nodes + `set_missions` loop `range(3)` -> `range(6)`. Title
    layout: six lines at 16 px spacing from y=418 (418, 434,
    450, 466, 482, 498) — Day 3 inspects `hud.tscn` TitleScreen
    children first and adjusts only if an overlap exists; the
    existing three lines move from 20 px to 16 px spacing.
- **Lantern cosmetics** (GDD §3 point 7, the last unbuilt formula
  point; the M4 DRAFT's Day 3): the hero's gold helmet changes
  colour — and leaves a matching trail — as ranks are earned.
  Auto-equip only (no picker UI — the cosmetic IS the display).
  - Unlock rule: Gold lantern = default (always). Violet =
    unlock when any level reaches Silver. Ember = unlock when any
    level reaches Gold. Ghost (pale white) = unlock when any level
    reaches Platinum. Unlock state derives from the saved ranks
    every boot — no new save keys.
  - `scripts/player_controller.gd`: parameterise the helmet
    colours in `_build_hero_sprite` (helmet base/light/dark as
    arguments; dreads/skin/face unchanged) + NEW public method
    `set_lantern(color_name: String)` that rebuilds the sprite
    with the named palette (gold (1.00,0.80,0.25)/(1.00,0.95,0.65)/
    (0.70,0.43,0.09); violet (0.62,0.42,0.95)/(0.92,0.84,1.00)/
    (0.28,0.15,0.48); ember (1.00,0.55,0.15)/(1.00,0.85,0.55)/
    (0.65,0.25,0.05); ghost (0.92,0.94,1.00)/(1.00,1.00,1.00)/
    (0.55,0.58,0.70)). Unknown names fall back to gold.
  - `scripts/main.gd`: `_ready()` computes the highest unlocked
    lantern from the save ranks and calls
    `_player.set_lantern(...)`; a trail timer in `_process` (PLAY
    only, player alive and moving): every 0.12s spawn a 2-particle
    burst at the player position in the lantern colour (lifetime
    0.30s, speed 10, gravity 0) via the existing `_particles`.
    Trail never affects gameplay. On win, toast the unlock when a
    new lantern is earned this run ("NEW LANTERN: EMBER!" — only
    when the rank earned this run unlocks a higher lantern than
    the run started with).
  - `CHANGELOG.md`: append the Day 3 lines (same 0.4.0 entry).
- **Low-meter warning pulse** (juice): when the meter is below 25
  in a draining world (Underworld/Void), the HUD meter fill pulses
  (alpha oscillates 0.45–1.0 at ~6 Hz). `scripts/hud.gd`: `set_meter`
  records value + world; a `_process` drives the pulse only while
  low-and-draining (no pulse in the Overworld, no pulse at/above
  25). HUD has no `_process` today — add one, cheap and gated.
- **Verification (new battery `tests/m4_day3_battery.gd`, Q44–Q49):**
  - Q44 Platinum: finish + all shards + under par + 0 deaths ->
    Platinum; the same run with 1 death -> Gold (not Platinum);
    Platinum stored, shown on the win screen and the level row; a
    later worse run never lowers it to Gold.
  - Q45 New missions: Void Walker completes on the 5th Void shard
    (cumulative, persists); Deathless Gate completes on a
    0-death L4 win and not on a 1-death L4 win; Gold Rush
    completes when a Gold (or Platinum) rank is saved and not on
    Bronze/Silver; none re-complete.
  - Q46 Mission display: the title shows 6 mission lines with
    correct DONE/-- states; old saves gain the three new mission
    keys (false) on boot with the repair persisted.
  - Q47 Lantern cosmetics: helmet tint changes with the highest
    unlocked lantern (Silver -> violet, Gold -> ember, Platinum
    -> ghost; default gold); the trail spawns while moving in the
    equipped colour and never spawns when still; unlock toasts
    fire only on a newly-earned lantern.
  - Q48 Low-meter pulse: meter < 25 in Underworld/Void pulses the
    fill alpha; meter >= 25 does not pulse; Overworld never pulses
    (it refills); the pulse never moves the HUD or blocks input.
  - Q49 (re-run, not new): the Q34–Q43 paths still pass with Day
    3's changes; the export .pck stays under 5 MB.
  - Full regression (Q0–Q32 updated + Q34–Q49) 0 FAIL.

## §2 — Verification pattern (all three days)
Same as M1–M3: `godot --headless --import` first, then
`--check-only` on changed scripts, then the day battery, then the
FULL regression (every battery: `q_battery`, `save_smoke`,
`m2_p0/p1/p2_smoke`, `m3_p0a/p0b/p1_smoke`, `ui_smoke`,
`q12_q22_battery`, `q23_q32_battery`, `m4_day1/2/3_battery`),
then web export (`--headless --export-release Web`) + Chromium
play check of the new content (0 console errors), then the itch
DRAFT update (DRAFT ONLY — the coordinator/parent runs the browser
task; a build subagent cannot browse). **One Godot process at a
time** — concurrent runs share `user://shiftworlds.save.v1` and
corrupt it. Delete the save at every smoke-test start. Web builds
ASCII only. Never claim anything verified that was not run.

## §3 — Cut list (M4 does NOT include)
Mission rotation (six fixed missions is the set); currency shop;
daily objectives; leaderboards; multiplayer; paid anything; new
chaser types beyond the two that exist; any gravity change in the
Void; a new Blender render; key-art wiring (verdict-gated — still
pending, NOT in M4); any change to L1–L4 grids (copied verbatim);
any change to the frozen numbers in §0 without a spec change.

---

## REDIRECT — 15 LEVELS TOTAL (Detreck, 2026-11-15 ~16:51 EST)

Detreck scaled the order: "push A LOT of levels — 15 levels total — because levels are quick to build." Levels are now the priority; the Day 2 (Rift Spikes + Lantern Shards) and Day 3 (Platinum + missions + lantern cosmetics + low-meter pulse) mechanics stay in the plan AFTER the levels.

Current state at redirect: Day 1 DONE (L5 "The Long Night", v0.4.0, full regression 1133/1133 measured across 12 batteries — note: the 1151 baseline from the M3 era does not reconcile with measured per-battery counts; report measured totals).

### The 11 new levels (L6–L15)

All use ONLY existing mechanics (gaps, walls + timed gates, moving/float platforms, regular + crossing chasers, checkpoints, 3-world shards). No new systems. Grid 30x17, tile 32. Jumpable gap <= 5 tiles (160px < ~183px range); 7-wide pit needs a platform. Each level solver-verified win + win+all-shards (extend docs/tools/l5_grid_check.py to loop all levels in levels.json).

| # | Name | Par | Shards | Signature |
|---|------|-----|--------|-----------|
| 6 | Echo Steps | 165 | 9 (3/3/3) | Wall x=15 Void timed gate, regular chaser [10,13], checkpoint [12,13]; OW 0-6, gap 7-11, floor 12-20, wall, floor 21-29; UW full floor; Void floor 8-16. Shards OW [4,12],[15,11],[27,12]; UW [10,12],[22,12],[28,12]; Void [12,12],[14,10],[16,10] |
| 7 | Twin Shadows | 180 | 9 | TWO regular chasers [10,13],[20,13]; OW pit 16-22 crossed by OW platform [15,12]->[20,12]; checkpoints [15,13],[24,13]. Shards OW [5,12],[19,11],[28,12]; UW [8,12],[24,12],[28,12]; Void [10,12],[14,10],[18,10] |
| 8 | The Long Hall | 195 | 9 | Two 5-wide gaps (14-18, 24-28?) — keep gaps 14-18 only + gate island; timed gate wall x=12 Void; crossing chaser [22,13] wake 18; checkpoint [19,13]. Shards OW [4,12],[16,11],[28,12]; UW [9,12],[20,12],[27,12]; Void [11,12],[15,10],[21,10] |
| 9 | Undertow | 210 | 9 | UW-heavy; regular [8,13] + crossing [20,13] wake 16; OW gap 7-11, wall x=15 Void gate, pit 17-23 platform; Void floor 10-18. Shards OW [3,12],[20,11],[27,12]; UW [6,12],[13,12],[25,12]; Void [11,12],[15,10],[17,10] |
| 10 | The Gauntlet | 225 | 9 | Everything: gaps 7-11 + pit 17-23 platform, wall x=15 Void gate, regular [10,13] + crossing [22,13] wake 18, checkpoints [12,13],[24,13]. Shards OW [5,12],[19,11],[28,12]; UW [9,12],[14,12],[26,12]; Void [12,12],[16,10],[24,10] |
| 11 | Crosswind | 240 | 9 | TWO crossing chasers [14,13] wake 10 + [24,13] wake 20; wall x=20 Void gate; checkpoint [15,13]. Shards OW [4,12],[18,11],[28,12]; UW [7,12],[16,12],[27,12]; Void [9,12],[13,10],[20,10] |
| 12 | The Deep End | 255 | 9 | Void-heavy: Void floor 8-24 + Void float platform [18,12]->[23,12] over pit 17-23; wall x=15 Void gate; regular [10,13]; checkpoints [12,13],[24,13]. Shards OW [5,12],[19,11],[28,12]; UW [9,12],[20,12],[27,12]; Void [10,12],[16,10],[22,10] |
| 13 | Mirror Maze | 270 | 9 | TWO walls: x=10 Void gate + x=20 Void gate (verify loader supports 2 timed gates; if not, use 1 gate + 1 wall with jumpable gap over it — NO, walls are full height: fall back to single gate at x=10 and a 5-wide gap at 20-24); platform OW [12,12]->[17,12] over pit 13-19; regular [8,13] + crossing [22,13] wake 18; checkpoints [11,13],[21,13]. Shards OW [5,12],[15,11],[28,12]; UW [3,12],[18,12],[26,12]; Void [9,12],[14,10],[21,10] |
| 14 | The Last Door | 285 | 9 | L5 layout remixed: + crossing chaser [22,13] wake 18 alongside regular [10,13]; riskier shard spots over pits/Void. Checkpoints [12,13],[24,13]. Shards OW [5,12],[19,11],[28,12]; UW [9,12],[14,12],[28,12]; Void [12,12],[16,10],[24,10] |
| 15 | The Rift Heart | 300 | 11 (4/4/3) | FINALE: L5 layout + both chaser types + timed gate + platforms; checkpoints [12,13],[24,13]. Shards OW [4,12],[19,11],[26,12],[28,12]; UW [8,12],[13,12],[25,12],[28,12]; Void [11,12],[15,10],[23,10] |

Builder may adjust coordinates/shard spots as needed — the SOLVER result (win + win+all-shards per level) is the authority, not these sketches. If a sketch proves unsolvable, change the geometry, note the change, and re-run the solver.

### Title-screen level select — 3 rows x 5 columns

Current (v0.4.0): LevelSelect 120,320-840,470; one row, buttons 128x44 at x 10/154/298/442/586, info labels 48-94. Title 70-160, Tagline 164-196, Play 210-276, Best 284-310, Missions 418/438/458, Footer 478-504.

New layout (touch ONLY hud.tscn offsets + add LevelButton_6..15 / LevelInfo_6..15 mirroring _1.._5):
- LevelSelect stays 120,320-840,470. Row pitch 48: row r (0,1,2): button top 48r, bottom 48r+30; info top 48r+32, bottom 48r+48 (row 3 info bottom = 144 < 150). Button font stays 20, info font stays 14.
- MissionLine_1/2/3 move to 466-482 / 482-498 / 498-514.
- FooterLabel moves to 518-538, font 16 -> 14.
- Verify with a Chromium title-screen screenshot: all 15 buttons + info labels visible, no overlaps with missions/footer, no clipping.

### Code changes (15-level world)

- data/levels.json: append L6-L15 (L1-L5 byte-identical).
- scenes/level_6.tscn .. level_15.tscn: new, mirror level_5.tscn with level_index 5..14 and each level's positions.
- scripts/save_manager.gd: LAST_LEVEL 15, _KNOWN_LEVELS + level_6..level_15, level_6..15 bests/ranks defaults.
- scripts/level_loader.gd: clamp 1..15.
- scripts/main.gd: NEXT/replay/unlock bounds <15, level select range(1,16).
- scripts/hud.gd: button loop range(1,16), show_title range(15), select clamp 0..14, _apply_level_row loop range(15).
- VERSION 0.5.0 + CHANGELOG entry (15 levels, names + pars).
- Solver: extend docs/tools/l5_grid_check.py to check ALL levels in levels.json (win + win+all-shards each); keep it in docs/ (export excludes docs/*).
- Battery: new tests/m4_levels_battery.gd — 15 buttons render + locked states, NEXT chain L5->L15, L15 win shows "All levels cleared!", save migration (old 5-level save loads, unlocked preserved), ONE live end-to-end win on a new level (L6, same pattern as Q34), L15 par/rank sanity. Update in place every stale 5-level assertion across ALL batteries (m4_day1 Q37/Q38, q23_q32, q12_q22, m2_p0/p1, m3_p1, ui_smoke — grep for 5-level / LAST_LEVEL / range(1, 6) assumptions).
- Verification bar: godot --headless --import, --check-only changed scripts, solver exit 0 all 15 levels, new battery green, FULL regression green (report measured totals per battery — the old 1151 baseline does not reconcile; do not claim it). One Godot process at a time. Delete user://shiftworlds.save.v1 at battery starts. Web export + Chromium play check are the coordinator's job, not the builder's.

### LEVELS PHASE — COMPLETE 2026-11-15 ~19:30 EST (v0.5.0)

- L6-L15 built, solver PASS win + win+all-shards all 15 levels, new battery Q50-Q55 197/197, FULL regression 1536/1536 across 16 batteries (measured per battery).
- Web export clean (pck 2,772,316 B); Chromium play check green, 0 console errors; title shows all 15 buttons, no overlaps; PLAY + move + Space-flip verified live (L1 — L15 correctly locked behind progression).
- Zip: export/shiftworlds-web.zip (12,745,167 B, sha256 94d49b3c0482578495eb3860024d0cf327542d203c93622e6e65cef061e98323). Itch DRAFT update is the parent's browser job — draft still serves v0.3.1 until updated.
- Day 2/3 mechanics queued, not built yet.
