# SHIFTWORLDS — FreeBuff web prompts for M2 (SELF-CONTAINED, paste as TEXT)

The web model has NO file access — it cannot read the spec or the
project. Every prompt below inlines everything the model needs: frozen
numbers, the exact file list, the frozen API contracts, and the full
Level 1 + Level 2 + Level 3 layouts. Copy each prompt verbatim into
the SAME FreeBuff chat used for M1 (one prompt per run, in order:
M2-P0, then M2-P1, then M2-P2). Model: GLM if offered, else the free
default (Freebuff 1.5 Balanced). Nothing bought. After each run,
verify the returned files exist on disk (grep/mtime) before sending
the next prompt. M1 is DONE + VERIFIED — these runs EXTEND it; they
never rebuild it from scratch.

## Shared rules for every prompt (also stated inside each prompt)

- Godot 4.7, GDScript only. No C#, no plugins, no external assets.
- All art is code-drawn (32x32 sprites, drawn in code or from
  generated textures). All audio is synthesized (pre-rendered
  AudioStreamWAVs from code, following the existing audio_manager
  pattern — no audio files).
- NEVER use `var x := dict.get(...)` or `:=` on any call that returns
  Variant — declare the type explicitly (`var x: Variant = ...`).
  Variant inference is treated as an error in this project.
- Programmatic input uses `Input.action_press(action)` /
  `Input.action_release(action)` — `Input.parse_input_event` does NOT
  update `Input.is_action_pressed`.
- In .tscn files, a Transform3D takes EXACTLY 12 values. Prefer
  `position = Vector2(x, y)` for 2D nodes (as the M1 scenes do) and
  never invent a Transform3D.
- Return the COMPLETE contents of every file you create or change,
  fenced in code blocks with the file path as the header. Never a diff,
  never "the rest is unchanged".
- Style: chunky, bright, playful UI — thick outlines, pill buttons with
  depth, saturated per-element colors. Gold is the hero color
  (Overworld), violet is the Underworld, black + gold is the Void.
  Hero look: gold helmet, black dreads.

## Frozen numbers (all prompts — M1 numbers carry over unchanged)

Viewport 960x540. Tile/sprite 32x32. Player move 220 px/s. Jump
velocity -520, gravity 1400, coyote 0.1s, jump buffer 0.1s, jump cut
0.45. Shift meter max 100, drains 12.5/s in Underworld, drains 25.0/s
in the Void, refills 25/s in the Overworld ONLY. Meter empty in
Underworld or Void = forced shift straight back to the Overworld (no
death). Shifting into solid ground in the target world = PHASE CRASH
death. Crossfade 0.25s, inactive worlds ghosted at 35% opacity.
Chaser 60 px/s, Underworld only (regular), touch = death, linger 3.0s
in the Overworld before fading out, catch cooldown 0.6s. Death freeze
0.4s, instant respawn at the current checkpoint. Par times: Level 1
60s, Level 2 75s, Level 3 90s. Shards: Level 1 = 3, Level 2 = 5,
Level 3 = 7. Moving platform speed 40 px/s, dwell 0.5s at each end,
3 tiles wide (96x16 px). Float bob +/-8 px. Timed gate window 3.0s.
Crossing chaser: 6.0s per world, telegraph 1.0s before crossing.

## Frozen input actions (project.godot — already exists, do not change)

move_left (Left, A), move_right (Right, D), jump (Z, Up, W),
shift (Space), pause (P), mute (M).

## Frozen API contracts (M1 state — what already exists on disk)

- SaveManager (class_name SaveManager, extends RefCounted):
  load_save() -> Dictionary; save_game(data: Dictionary) -> void;
  default_save() -> Dictionary; get_best() -> Dictionary
  {time: float, shards: int, deaths: int} (Level 1);
  set_best(time: float, shards: int, deaths: int) -> void;
  get_settings() -> Dictionary {muted: bool, tutorial_seen: bool};
  save_settings(settings: Dictionary) -> void.
  Path: user://shiftworlds.save.v1. Boot sanitizer: validate and coerce
  every field, drop unknown keys, persist the repair. LAST_LEVEL = 1.
- WorldManager (class_name WorldManager, extends Node2D): signals
  world_changed(is_underworld: bool), meter_changed(value: float),
  phase_crash, forced_shift; vars is_underworld: bool, meter: float;
  consts METER_MAX = 100.0, DRAIN = 12.5, REFILL = 25.0,
  CROSSFADE_TIME = 0.25, GHOST_ALPHA = 0.35; methods shift() -> void,
  is_solid_at(tile: Vector2i, world: String) -> bool,
  reset_level() -> void, get_spawn_position() -> Vector2,
  get_checkpoint_position() -> Vector2, get_gate_tile() -> Vector2i,
  get_active_world_name() -> String. Two TileMapLayers
  (OverworldLayer gold, UnderworldLayer violet), level_index export.
  Level data comes from data/levels.json (see layouts below).
- PlayerController (class_name PlayerController, extends
  CharacterBody2D): signals died(reason: String), jumped; consts
  SPEED = 220.0, JUMP_VELOCITY = -520.0, GRAVITY = 1400.0,
  COYOTE_TIME = 0.1, JUMP_BUFFER_TIME = 0.1, JUMP_CUT = 0.45,
  FALL_DEATH_Y = 660.0; var alive: bool; methods respawn(pos: Vector2)
  -> void, get_tile_pos() -> Vector2i, die(reason: String) -> void.
- Main (scripts/main.gd, on the Main node — NO class_name in M1):
  states TITLE, PLAY, WIN; consts PAR_TIME = 60.0,
  DEATH_FREEZE = 0.4; tutorial markers [6,13] / [13,13] / [22,10],
  verbs MOVE/JUMP/SHIFT, hints "Reach the glowing marker." /
  "Clear the gap in the floor." / "Shift, then grab the ghosted
  shard."; static _auto_start: bool (set before a scene reload to
  skip the title); methods _start_game(), _on_death(reason: String),
  _on_win(), _restart(), _save_best() -> Dictionary. Wires:
  player died/jumped, world world_changed/meter_changed/phase_crash/
  forced_shift, chaser caught, gate entered, HUD play/pause/mute/
  replay/skip_step. Death = toast ("PHASE CRASH!" / "CAUGHT!" /
  "WHOOSH!"), 0.4s freeze, reset_level + respawn at checkpoint.
  Win = best save + win screen + fanfare. Tutorial runs on first
  play only (settings tutorial_seen), SKIP link after Step 1.
- Shard (class_name Shard, extends Area2D): signal collected(shard);
  var world: String ("overworld"/"underworld"), var active: bool;
  methods setup(pos: Vector2, world_name: String) -> void,
  set_active(value: bool) -> void. 32x32 code-drawn diamond (gold in
  Overworld, violet in Underworld), spin + bob, ghosted 35% and
  non-collectible while its world is inactive.
- Chaser (class_name Chaser, extends Area2D): signal caught; const
  SPEED = 60.0, LINGER_TIME = 3.0, FADE_TIME = 0.45,
  FROZEN_ALPHA = 0.55, CATCH_COOLDOWN = 0.6; var is_active: bool;
  methods activate() -> void, freeze() -> void, fade_out() -> void.
  Wakes on first Underworld entry, drifts 60 px/s toward the player
  while the Underworld is active, freezes in the Overworld, fades
  out after 3s in the Overworld. Touch = caught.
- RiftGate (class_name RiftGate, extends Area2D): signal entered.
  Fires ONLY while the Overworld is active (checks
  _world.is_underworld and returns otherwise); re-checks overlap on
  world_changed (shifting into the Overworld while standing in the
  gate still wins). Uses set_deferred("monitoring", false) inside
  body_entered — never set monitoring directly in the signal.
- HUD (class_name HUD, extends CanvasLayer): signals play_pressed,
  pause_pressed, mute_pressed, replay_pressed, skip_step_pressed;
  methods set_meter(value: float, is_underworld: bool) -> void,
  set_shards(got: int, total: int) -> void, set_timer(t: float) -> void,
  show_toast(text: String) -> void,
  show_win(time: float, shards: int, deaths: int, best: Dictionary)
  -> void, show_title(best: Dictionary) -> void, show_play() -> void,
  set_paused(paused: bool) -> void, set_muted(muted: bool) -> void,
  show_step(title: String, hint: String, allow_skip: bool) -> void,
  hide_step() -> void. Nodes are found by name with find_child.
  Meter tint: gold in Overworld, violet in Underworld. PAR_TIME = 60.0.
  The NEXT button currently shows "Level 2 coming in M2".
- TouchControls (class_name TouchControls, extends CanvasLayer):
  static func should_show() -> bool; buttons dispatch REAL Input
  actions (Input.action_press / action_release); touch-action none
  on the web canvas.
- AudioManager (class_name AudioManager, extends Node): methods
  play_sfx(sfx_name: String) -> void, set_muted(m: bool) -> void,
  is_muted() -> bool, set_world(is_underworld: bool) -> void.
  SFX names: "shift", "jump", "shard", "hiss", "crash", "fanfare",
  "click". SFX are pre-rendered once at boot into AudioStreamWAVs
  and played from a pool of 4 players (round-robin); music is two
  pre-rendered looping tone patterns built by
  _make_music_stream(freqs: Array, step_time: float, gain: float)
  -> AudioStreamWAV (bright C-major / shadow minor) crossfaded over
  0.25s on shift; mute persisted via SaveManager settings; first
  input event unlocks audio (web audio policy).

## Level layouts (all prompts — the model designs nothing here)

Grid 30 wide x 17 tall, tile 32. Positions are TILE coords (col, row),
origin top-left; code converts with *32 (+16 to center a sprite).
Legend: "#" = solid, "." = empty. Every row must be exactly 30 chars.
Jump budget: max jump height 96.6 px (~3.0 tiles), max running range
163 px (~5.1 tiles). Design limits used: rises <= 2 tiles, gaps <= 4
tiles centre-to-centre; a 5-wide pit is 6 tile-centres (192 px) and is
NOT jumpable. All three levels were verified reachable with a grid
solver (every shard, checkpoint, and gate reachable; rises <= 2).

### Level 1 — "The First Shift" (par 60s, 3 shards) — COPY VERBATIM
- player_spawn [2, 13]; checkpoint [2, 13]; gate [28, 13];
  chaser_spawn [16, 13].
- Shards: [8, 12] overworld; [15, 12] overworld; [22, 10] underworld.
- Overworld rows 0-9: all "." (30 dots each).
  Row 10: "..................#......###.."
  Rows 11, 12, 13: "..................#..........."
  Rows 14, 15, 16: "###########..#################"
- Underworld rows 0-10: all ".".
  Row 11: "....................#####....."
  Rows 12, 13: all ".".
  Rows 14, 15, 16: "##############################"

### Level 2 — "Crossed Paths" (par 75s, 5 shards)
- player_spawn [2, 13]; checkpoints [[2, 13], [22, 13]];
  gate [28, 13]; chaser_spawn [14, 13];
  crossing_chaser_spawn [24, 13], wake_x 21.
- Shards: [5, 12] overworld; [13, 12] overworld; [16, 12]
  underworld; [24, 12] underworld; [26, 12] overworld.
- Platforms: [{world "overworld", waypoints [[14, 12], [21, 12]],
  speed 40, wait 0.5, width 3}]. This platform is the ONLY way
  across the 5-wide Overworld pit at x=16-20; the Underworld bridge
  below it runs x=0-17 and ends at a 4-tall wall at x=18.
- Overworld rows 0-13: all "." (30 dots each).
  Rows 14, 15, 16: "#########...####.....#########"
  (9 solid, 3 gap at x=9-11, 4 solid, 5 pit at x=16-20, 9 solid).
- Underworld rows 0-9: all ".".
  Rows 10, 11, 12, 13: "..................#..........."
  (18 dots, "#" at x=18, 11 dots — the 4-tall wall).
  Rows 14, 15, 16: "##################...#########"
  (18 solid, 3 gap at x=18-20, 9 solid).

### Level 3 — "The Void Opens" (par 90s, 7 shards)
- player_spawn [2, 13]; checkpoints [[2, 13], [17, 13]];
  gate [28, 13]; chaser_spawn [12, 13];
  crossing_chaser_spawn [23, 13], wake_x 20.
- Shards: [4, 12] overworld; [8, 12] underworld; [12, 12] void;
  [18, 12] overworld; [20, 12] underworld; [24, 10] void;
  [27, 12] overworld.
- Platforms: [{world "void", float true, waypoints [[20, 12],
  [27, 12]], speed 40, wait 0.5, width 3, bob 8}]. Board it by
  jumping from the Overworld/UW floor and shifting mid-air into
  the Void (its top is 64 px above the floor).
- Timed gates: [{tiles [[15, 12], [15, 13]], open_world "void",
  window 3.0}]. The wall around it (x=15, rows 10-11, in the
  Overworld AND Underworld grids) is 4 tiles tall counting the
  gate — it cannot be jumped over.
- Overworld rows 0-9: all ".".
  Rows 10, 11: "...............#.............."
  (15 dots, "#" at x=15, 14 dots).
  Rows 12, 13: all ".".
  Rows 14, 15, 16: "#######...############.....###"
  (7 solid, 3 gap at x=7-9, 12 solid, 5 pit at x=22-26, 3 solid).
- Underworld rows 0-9: all ".".
  Rows 10, 11: "...............#.............." (same wall at x=15).
  Rows 12, 13: all ".".
  Rows 14, 15, 16: "######################.....###"
  (22 solid x=0-21, 5 gap at x=22-26, 3 solid — the bridge runs
  under the whole gate corridor, so the player can stand in the
  Underworld at the wall and shift onward to the Void).
- Void rows 0-13: all ".".
  Rows 14, 15, 16: "..........##########.........."
  (10 dots, 10 solid x=10-19, 10 dots — the Void has floor ONLY
  under the gate corridor; entering the Void at x<10 or x>19 is a
  fall, and the end pit x=20-29 is crossed on the float platform).

---

## M2-P0 — WorldManager 3-world cycle + Void, SaveManager extension, levels.json (run first)

Continue the Godot 4.7 SHIFTWORLDS project from M1. The M1 APIs above
already exist — use them exactly as written. You have no file access —
everything you need is in this prompt. Create/change exactly these
files, printing the COMPLETE contents of each one, fenced, with the
file path as the header. Never a diff.

1. scripts/world_manager.gd — COMPLETE rewrite (class_name
   WorldManager extends Node2D). Keep every M1 behaviour, add the
   third world:
   - New consts: DRAIN_VOID = 25.0. Void tile colours: face
     Color(0.08, 0.07, 0.10), top Color(1.0, 0.80, 0.25), shadow
     Color(0.0, 0.0, 0.0) (black + gold).
   - New vars: current_world: String = "overworld" (the source of
     truth); is_void: bool = false. Keep is_underworld: bool as a
     DERIVED var, updated on every shift: true whenever the world
     is NOT the Overworld (so it is true in the Void too — the gate
     relies on this).
   - The signal CHANGES: world_changed(world_name: String) replaces
     world_changed(is_underworld: bool). Keep meter_changed(value:
     float), phase_crash, forced_shift. Add signal
     checkpoint_reached.
   - New const/export: a third TileMapLayer "VoidLayer" (export
     void_layer_path, default NodePath("../VoidLayer")). Paint it
     from the "void" grid with the Void colours. _update_solidity
     toggles all three layers (only the active world's layer has
     collision). _crossfade tweens all three layers (active 1.0,
     inactive 0.35).
   - _load_level: read the "void" grid too (level.get("void", []) —
     a level with no "void" key has an all-empty Void). The level's
     worlds are ["overworld", "underworld"] plus "void" ONLY when
     the level dict HAS a "void" key — expose
     get_worlds() -> Array[String]. Also read "par" (default 60.0)
     and "checkpoints" (array of [x, y] tile pairs, default
     [[2, 13]]); expose get_par() -> float. Keep the existing
     behaviour of accepting BOTH a top-level "levels" array and a
     single level object, and keep the level_index export (0-based).
   - shift(): advance current_world to the NEXT world in
     get_worlds() (Overworld -> Underworld -> Void -> Overworld on
     Level 3; Overworld <-> Underworld on Levels 1-2). Then
     _update_solidity, _crossfade, emit world_changed(current_world),
     then _check_phase_crash (all worlds). Keep is_underworld and
     is_void in sync.
   - _process(delta): if the world is "underworld", drain the meter
     12.5/s; if "void", drain 25.0/s; if "overworld", refill 25/s
     (cap 0..100, emit meter_changed). At 0 in the Underworld OR
     the Void: forced shift STRAIGHT to the Overworld (set
     current_world = "overworld", update solidity/crossfade, emit
     world_changed + forced_shift, NO death, NO phase-crash check).
   - reset_level(): world = "overworld", meter = 100, checkpoint
     index back to 0, layers reset (Overworld 1.0, others 0.35).
   - Checkpoints: track _checkpoint_index (int, starts 0). In
     _process, if the player's tile (via _player.get_tile_pos())
     matches checkpoints[i] for i > _checkpoint_index, set
     _checkpoint_index = i and emit checkpoint_reached.
     get_checkpoint_position() returns the CURRENT checkpoint
     (same signature as M1). get_spawn_position(),
     get_gate_tile(), get_active_world_name(),
     is_solid_at(tile, world) keep their M1 signatures; is_solid_at
     must work for "void" too (a level with no void grid returns
     false for every Void tile).
   - Keep _make_tile_set, _paint_grid, _tile_to_world, _to_rows,
     _to_tile, _safe_int, _ink, _place_player exactly as in M1.
2. scripts/save_manager.gd — COMPLETE rewrite (class_name
   SaveManager extends RefCounted). Keep the filename
   user://shiftworlds.save.v1 and SAVE_VERSION = 1, and keep
   load_save / save_game / default_save / get_best / set_best /
   get_settings / save_settings with their M1 signatures and
   behaviour. Changes:
   - LAST_LEVEL: 1 -> 3.
   - Add to _KNOWN_TOP_KEYS: "bests", "ranks", "missions",
     "mission_progress".
   - default_save() returns the M1 shape PLUS:
     "bests": {"level_1": {"time": 0.0, "shards": 0, "deaths": 0},
     "level_2": {"time": 0.0, "shards": 0, "deaths": 0}, "level_3":
     {"time": 0.0, "shards": 0, "deaths": 0}},
     "ranks": {"level_1": "", "level_2": "", "level_3": ""},
     "missions": {"shadow_collector": false, "clean_run_2": false,
     "beat_par_1": false},
     "mission_progress": {"shadow_collector": 0, "clean_run_2": 0,
     "beat_par_1": 0}.
     The legacy "best" key stays in default_save (mirror of
     bests["level_1"]).
   - _ensure_shape(): migrate old saves — if "bests" is missing or
     not a Dictionary, seed bests["level_1"] from the legacy "best"
     when its time > 0, otherwise defaults; fill missing "ranks" /
     "missions" / "mission_progress" from defaults; clamp
     unlocked_level to [1, 3]. Sanitize "bests" entries exactly like
     "best" (time float >= 0, shards int 0..7, deaths int >= 0);
     "ranks" values outside "", "bronze", "silver", "gold" become
     ""; "missions" values coerce to bool; "mission_progress" values
     coerce to int >= 0. Unknown keys are dropped (M1 behaviour).
     Whenever set_best_for writes bests["level_1"], also write the
     legacy "best" key with the same values.
   - New methods: get_best_for(level_id: String) -> Dictionary
     (level_id is "level_1" / "level_2" / "level_3"; unknown id
     returns {"time": 0.0, "shards": 0, "deaths": 0});
     set_best_for(level_id: String, time: float, shards: int,
     deaths: int) -> void (only writes when the new time is better:
     existing best time <= 0.0 or time < existing time; a slower
     replay never overwrites a better best);
     get_rank(level_id: String) -> String;
     set_rank(level_id: String, rank: String) -> void (only
     upgrades: "" < "bronze" < "silver" < "gold"; a worse run never
     lowers the stored rank);
     get_missions() -> Dictionary;
     set_mission_done(mission_id: String) -> void;
     record_shard(shard_id: String) -> void (append the id to
     "shards_collected" if absent, then save);
     get_shards_collected() -> Array;
     get_unlocked_level() -> int;
     set_unlocked_level(n: int) -> void (clamp n to [1, 3], then
     save).
   - Keep the _sanitize_int / _sanitize_float / _sanitize_bool /
     _fill_defaults / _shapes_equal helpers.
3. data/levels.json — COMPLETE rewrite: {"levels": [Level 1, Level 2,
   Level 3]} using the layouts in this prompt. Level 1 is copied
   VERBATIM (name "Level 1 — The First Shift", width 30, height 17,
   tile 32, player_spawn [2, 13], checkpoint [2, 13], gate [28, 13],
   chaser_spawn [16, 13], shards and grids exactly as in this
   prompt; ALSO add "checkpoints": [[2, 13]] and "par": 60 to
   Level 1). Level 2: name "Level 2 — Crossed Paths", width 30,
   height 17, tile 32, player_spawn [2, 13], checkpoints
   [[2, 13], [22, 13]], gate [28, 13], chaser_spawn [14, 13],
   crossing_chaser_spawn [24, 13], crossing_chaser_wake_x 21,
   par 75, shards and grids per this prompt, platforms
   [{world "overworld", waypoints [[14, 12], [21, 12]], speed 40,
   wait 0.5, width 3}]. Level 3: name "Level 3 — The Void Opens",
   width 30, height 17, tile 32, player_spawn [2, 13], checkpoints
   [[2, 13], [17, 13]], gate [28, 13], chaser_spawn [12, 13],
   crossing_chaser_spawn [23, 13], crossing_chaser_wake_x 20,
   par 90, shards and grids per this prompt, platforms
   [{world "void", float true, waypoints [[20, 12], [27, 12]],
   speed 40, wait 0.5, width 3, bob 8}], timed_gates [{tiles
   [[15, 12], [15, 13]], open_world "void", window 3.0}]. Verify
   every grid row is exactly 30 characters.
4. scripts/main.gd — COMPLETE rewrite, changing ONLY the
   world_changed listener for the new signal. Reproduce the M1
   main.gd behaviour EXACTLY (states TITLE/PLAY/WIN; consts
   PAR_TIME = 60.0, DEATH_FREEZE = 0.4; tutorial markers
   [6,13] / [13,13] / [22,10], verbs MOVE/JUMP/SHIFT, hints "Reach
   the glowing marker." / "Clear the gap in the floor." / "Shift,
   then grab the ghosted shard."; static _auto_start; _start_game /
   _on_death / _on_win / _restart / _save_best; death = toast +
   0.4s freeze + reset_level + respawn at checkpoint; win = best
   save + win screen + fanfare; tutorial first play only with SKIP
   after Step 1; HUD/audio/touch wiring; _unhandled_input for mute,
   pause, TITLE-start and WIN-restart on ui_accept/shift; marker
   ring drawing and pulsing; _toast_for mapping phase_crash ->
   "PHASE CRASH!", caught -> "CAUGHT!", else "WHOOSH!"). The ONLY
   change: _on_world_changed(is_underworld: bool) becomes
   _on_world_changed(world_name: String); inside it, use
   var is_underworld: bool = world_name != "overworld" and keep
   every other line identical (set_meter, set_world, shard
   set_active by world name, chaser activate/freeze).
5. scripts/rift_gate.gd — COMPLETE rewrite, changing ONLY the
   world_changed listener. Reproduce the M1 rift_gate.gd EXACTLY
   (signal entered; gate fires only in the Overworld; overlap
   re-check on world change; set_deferred("monitoring", false)
   inside body_entered; code-drawn gold/violet sprite). The ONLY
   change: _on_world_changed(is_underworld: bool) becomes
   _on_world_changed(world_name: String), and its first line
   becomes `if world_name != "overworld": return`.

Do NOT change player_controller.gd, chaser.gd, shard.gd, hud.gd,
touch_controls.gd, audio_manager.gd, project.godot, export_presets.cfg,
or any .tscn file. Never use `var x := dict.get(...)`. When done,
print a short summary. After this run, Level 1 must still play
exactly as in M1 (same title, tutorial, win, save) — the only
visible difference is that WorldManager now knows three worlds.

---

## M2-P1 — Level 2 + Level 3 scenes, moving platforms, timed gates, crossing chaser, level loading, level select, NEXT wiring (run after M2-P0 verifies)

Continue the Godot 4.7 SHIFTWORLDS project from M1 + M2-P0. These
APIs already exist — do NOT change them, only use them: WorldManager
(3-world cycle, world_changed(world_name: String), meter, get_par(),
get_worlds(), checkpoint_reached, get_checkpoint_position(),
is_underworld derived, is_void), SaveManager (get_best_for,
set_best_for, get_rank, set_rank, get_missions, set_mission_done,
record_shard, get_shards_collected, get_best, set_best, get_settings,
save_settings, unlocked_level up to 3), PlayerController (SPEED 220,
JUMP_VELOCITY -520, GRAVITY 1400, died(reason), jumped, respawn(pos),
get_tile_pos(), alive), Shard (collected, world, setup, set_active),
Chaser (caught, SPEED 60, activate, freeze, fade_out), RiftGate
(entered, Overworld-only), HUD (M1 methods + see item 9 below),
TouchControls (should_show, real Input actions), AudioManager
(set_world(is_underworld: bool) — the M1 bool API is STILL in place;
the Void plays the shadow loop as a placeholder until M2-P2; do NOT
change audio_manager.gd in this run). Frozen numbers: platform speed
40 px/s, dwell 0.5s, width 3 tiles; timed gate window 3.0s; crossing
chaser 6.0s per world, telegraph 1.0s, speed 60 px/s; par L2 75s, L3
90s. Create these files, printing the COMPLETE contents of each,
fenced, with the file path as the header. Never a diff.

1. scripts/moving_platform.gd + scenes/moving_platform.tscn —
   class_name MovingPlatform extends AnimatableBody2D. Exports:
   waypoints: Array[Vector2] (tile coords — convert with *32 + 16
   to world pixels), speed: float = 40.0, wait_time: float = 0.5,
   platform_world: String = "overworld", float_bob: float = 0.0.
   In _ready: sync_to_physics = true; build a 96x16 collision
   shape and a code-drawn sprite (gold in Overworld, violet in
   Underworld, black + gold in the Void). In _physics_process:
   move toward the current waypoint at speed px/s, set
   constant_linear_velocity so the player standing on it is
   carried; on arrival wait wait_time seconds, then head for the
   next waypoint; ping-pong A -> B -> A (never teleport). If
   float_bob > 0.0, add a vertical sine offset of +/-float_bob px
   (~1.2s period) on top of the path. Method
   set_active(value: bool) -> void: when active, collision on and
   modulate 1.0; when inactive, collision off and modulate 0.35
   (ghosted, like the tiles).
2. scripts/timed_gate.gd + scenes/timed_gate.tscn — class_name
   TimedGate extends StaticBody2D. Exports: open_world: String =
   "void", window: float = 3.0. Signals: window_opened, tick,
   window_closed. State: closed (solid, opaque gold portcullis
   bars, code-drawn, 2 tiles tall) / open (passable, faded 35%,
   bars slid up, visible countdown pips showing whole seconds
   left). Method on_world_changed(world_name: String) -> void: if
   world_name == open_world, open for exactly window seconds (emit
   window_opened; emit tick once per whole second remaining,
   including the last second); otherwise close (emit
   window_closed). If the window expires while the player overlaps
   the gate, stay open (blinking) until the player leaves, then
   close — NEVER crush or kill the player. The gate's collision
   shape covers its 2 tiles; its position is set by the level
   scene (gate tiles [[15, 12], [15, 13]] in Level 3 — centre the
   node at tile [15, 12] + 16 px down, i.e. Vector2(496, 416)).
3. scripts/chaser.gd — COMPLETE rewrite (class_name Chaser extends
   Area2D). Keep ALL M1 behaviour for the regular chaser
   (activate/freeze/fade_out, SPEED 60, LINGER_TIME 3.0, FADE_TIME
   0.45, FROZEN_ALPHA 0.55, CATCH_COOLDOWN 0.6, drift toward the
   player, touch = caught, code-drawn shadow blob). Add crossing
   mode: exports crossing: bool = false,
   cross_interval: float = 6.0, telegraph_time: float = 1.0,
   cross_worlds: Array[String] = ["overworld", "underworld"],
   wake_x: int = 0. New signal cross_telegraph. New var
   current_world: String = "underworld". New method
   sync_to_world(active_world: String) -> void: when crossing is
   true, set monitoring on ONLY when current_world ==
   active_world, and set modulate 1.0 when they match / 0.55
   (ghost) when they do not. Crossing behaviour (only when
   crossing is true and is_active): a cross timer counts while the
   chaser is awake; at cross_interval - telegraph_time it
   telegraphs (sprite flashes gold/red + emit cross_telegraph);
   at cross_interval it flips current_world to the next world in
   cross_worlds and resets the timer. A crossing chaser NEVER
   freezes and NEVER fades out. Wake rule: a crossing chaser with
   wake_x > 0 stays dormant (hidden, monitoring off) until the
   player's tile.x >= wake_x (checked in its own _process via
   _player.get_tile_pos()), any world; a crossing chaser with
   wake_x == 0 wakes on the first Underworld entry like the
   regular chaser (Main still calls activate() on world change).
   Regular chasers (crossing false) ignore all of this.
4. scripts/shard.gd — COMPLETE rewrite, changing ONLY the Void
   colours. Reproduce the M1 shard.gd EXACTLY (signal
   collected(shard), var world, var active, setup(pos, world_name),
   set_active, spin + bob, ghost 35% + non-collectible while
   inactive, pop tween on collect, _check_overlap). The ONLY
   change: in _make_texture, add a third colour set for
   world_name == "void": body Color(0.85, 0.65, 0.15), core
   Color(1.0, 0.95, 0.65), rim Color(0.05, 0.04, 0.08)
   (black + gold). Overworld and Underworld colours unchanged.
5. scripts/main.gd — COMPLETE rewrite (now with class_name Main).
   Reproduce the M1 main.gd behaviour EXACTLY (states TITLE/PLAY/
   WIN; DEATH_FREEZE = 0.4; tutorial markers/hints/verbs; static
   _auto_start; _start_game / _on_death / _on_win / _restart /
   _save_best; death toast + freeze + checkpoint respawn; win +
   fanfare; tutorial first play only, Level 1 only — run it ONLY
   when selected_level == 1; HUD/audio/touch wiring;
   _unhandled_input for mute/pause/TITLE-start/WIN-restart).
   Changes and additions:
   - Top of file: `class_name Main` and
     `static var selected_level: int = 1` (1-based: 1, 2, 3).
   - Chasers are an ARRAY: in _ready, build _chasers:
     Array[Chaser] — if a $World/Chasers container node exists
     (Levels 2-3), use its children; OTHERWISE fall back to the
     single $World/Chaser node (Level 1 — use get_node_or_null for
     both lookups so Level 1 keeps working). Connect each chaser's
     caught signal. On world_changed: for a regular chaser call
     activate() / freeze() exactly as M1 did; for a crossing
     chaser call sync_to_world(world_name) instead (never
     activate/freeze it).
   - Platforms and gates: in _ready, collect the children of
     $World/Platforms into _platforms: Array[MovingPlatform] and
     the children of $World/Gates into _gates: Array[TimedGate] —
     use get_node_or_null for both containers (Level 1 has neither;
     the arrays are simply empty there). On world_changed call
     platform.set_active(world_name == platform.platform_world)
     for each platform and gate.on_world_changed(world_name) for
     each gate; connect each gate's tick signal to play the "click"
     SFX (placeholder — the real "tick" SFX arrives in M2-P2) and
     window_opened to nothing (the gate draws its own countdown).
   - Crossing telegraph: connect each crossing chaser's
     cross_telegraph signal to show the toast "IT CROSSES!" and
     play the "hiss" SFX (placeholder — the real "cross" SFX
     arrives in M2-P2).
   - Checkpoints: connect _world.checkpoint_reached to show the
     toast "CHECKPOINT!".
   - Per-level par: replace the PAR_TIME = 60.0 const with
     _par_time: float, set in _ready from _world.get_par().
     _on_win passes _par_time to the rank computation (below) and
     to the HUD (P2 changes the call — in THIS run keep calling
     _hud.show_win(_elapsed, _shards_collected, _deaths, best) with
     the M1 signature).
   - Per-level best + rank: replace _save_best() with
     _save_best_for_level() -> Dictionary: use
     _save.get_best_for(level_id) / set_best_for(level_id, ...) with
     level_id = "level_%d" % selected_level. Compute the rank:
     "bronze" always on a win; "silver" if shards collected ==
     total shards; "gold" if silver AND _elapsed < _par_time.
     Save it with _save.set_rank(level_id, rank) (it only upgrades).
     On a win, unlock the next level: if selected_level < 3,
     call _save.set_unlocked_level(selected_level + 1).
   - Shard recording: in _on_shard_collected, after the M1 lines
     (increment _shards_collected first, as M1 does), record the
     shard with _save.record_shard("L%d_%s_%d_%d" %
     [selected_level, shard.world, tile.x, tile.y]) where tile is
     the shard's tile position:
     Vector2i(int(shard.position.x / 32.0),
     int(shard.position.y / 32.0)). The id identifies the SHARD
     (its tile), not the order it was collected in — a run that
     collects the shards in a different order must still record
     the same ids, or the Shadow Collector mission double-counts.
   - Phase-crash counter: add _phase_crashes: int, reset to 0 in
     _start_game, incremented in _on_phase_crash. (M2-P2's missions
     need it; store it, do not use it yet.)
   - _on_world_changed(world_name: String): keep the M1 body
     (set_meter with world_name != "overworld", set_world with the
     SAME bool — the M1 bool audio API is still in place, Void plays
     the shadow loop as a placeholder — shard set_active, chaser
     handling per above, platform + gate handling per above).
   - Level select: connect _hud.level_selected (new signal, item 9)
     to _on_level_selected(index: int): set
     Main.selected_level = index, set _auto_start = true, play the
     "click" SFX, reload_current_scene(). NEXT: connect
     _hud.next_pressed (new signal, item 9) to _on_next_pressed():
     if selected_level < 3, set selected_level += 1, _auto_start =
     true, reload_current_scene(); else call
     _hud.show_next_note("All levels cleared!"). Keep
     _hud.replay_pressed connected to _restart exactly as in M1.
   - Title branch: in _set_state, the TITLE branch no longer calls
     _hud.show_title(_save.get_best()). It builds the levels array
     (item 9) and calls _hud.show_title(levels).
   - _on_meter_changed(value): keep the M1 body (set_meter with
     world_name != "overworld" — use _world.get_active_world_name()
     != "overworld").
6. scenes/level_2.tscn + scenes/level_3.tscn — NEW, mirroring
   scenes/level_1.tscn node-for-node (Main root with main.gd,
   Audio node, World node with OverworldLayer / UnderworldLayer /
   WorldManager / Shards / Chaser(s) / Gate / Player, UI instance
   of hud.tscn, TouchControls instance). Differences:
   - level_2.tscn: WorldManager level_index = 1. Shards node has 5
     shard instances at the levels.json positions ([5,12] =
     Vector2(176, 400), [13,12] = Vector2(432, 400), [16,12] =
     Vector2(528, 400) world "underworld", [24,12] = Vector2(784,
     400) world "underworld", [26,12] = Vector2(848, 400)).
     Chasers node has 2 chaser instances: regular at [14,13] =
     Vector2(464, 432), crossing at [24,13] = Vector2(784, 432)
     with crossing = true, cross_worlds ["overworld",
     "underworld"], wake_x = 21. Gate at [28,13] = Vector2(912,
     432). Player at [2,13] = Vector2(80, 432). Platforms node
     with 1 moving_platform instance: platform_world "overworld",
     waypoints [Vector2(464, 400), Vector2(688, 400)] (tiles
     [14,12] and [21,12] converted), speed 40, wait_time 0.5.
   - level_3.tscn: WorldManager level_index = 2. Add a third
     TileMapLayer "VoidLayer" under World (z_index -2, behind the
     Underworld layer). Shards node has 7 shard instances:
     [4,12] = Vector2(144, 400) overworld, [8,12] = Vector2(272,
     400) underworld, [12,12] = Vector2(400, 400) void, [18,12] =
     Vector2(592, 400) overworld, [20,12] = Vector2(656, 400)
     underworld, [24,10] = Vector2(784, 336) void, [27,12] =
     Vector2(880, 400) overworld. Chasers node has 2 instances:
     regular at [12,13] = Vector2(400, 432), crossing at [23,13]
     = Vector2(752, 432) with crossing = true, cross_worlds
     ["overworld", "underworld", "void"], wake_x = 20. Gate at
     [28,13] = Vector2(912, 432). Player at [2,13] = Vector2(80,
     432). Platforms node with 1 moving_platform instance:
     platform_world "void", float_bob 8.0, waypoints
     [Vector2(656, 400), Vector2(880, 400)] (tiles [20,12] and
     [27,12]), speed 40, wait_time 0.5. Gates node with 1
     timed_gate instance: open_world "void", window 3.0, position
     Vector2(496, 416) (covering tiles [15,12] and [15,13]).
   - In both scenes the node paths Main expects must exist exactly:
     $UI, $Audio, $TouchControls, $World/WorldManager, $World,
     $World/Player, $World/Chasers, $World/Gate, $World/Shards,
     $World/Platforms, $World/Gates. (Level 1 has a single $World/
     Chaser node; Levels 2-3 use a $World/Chasers container with
     the two chasers as children — Main's P1 rewrite reads the
     container. Do NOT change level_1.tscn.)
7. scripts/level_loader.gd — NEW (extends Node, no class_name
   needed): in _ready(), instance the level scene for
   Main.selected_level: `var path: String =
   "res://scenes/level_%d.tscn" % Main.selected_level`, load it,
   instantiate it, add it as a child. If the load fails, push an
   error and fall back to level_1.tscn.
8. scenes/main.tscn — COMPLETE rewrite: the root is now a plain
   Node with level_loader.gd attached (it was a wrapper instancing
   level_1.tscn in M1; project.godot still points here as the main
   scene, so the loader is what boots). Keep the file's node name
   "Main".
9. scripts/hud.gd + scenes/hud.tscn — COMPLETE rewrite of BOTH,
   changing ONLY the title screen (level select). Reproduce the M1
   hud.gd EXACTLY (all methods, signals, node lookups by name,
   meter/shards/timer/toast/win/title/play/pause/mute/tutorial).
   Changes:
   - New signal: level_selected(index: int).
   - show_title(best: Dictionary) becomes
     show_title(levels: Array) -> void, where each entry is a
     Dictionary {index: int, name: String, best: Dictionary,
     rank: String, unlocked: bool}. It fills the three level rows
     (see hud.tscn) and sets the BestLabel to the SELECTED level's
     best line ("BEST 39.8s 2 / 3 SHARDS" or "NO RUNS YET" when
     that level has no best). Main (item 5) now calls
     _hud.show_title(levels_array) instead of
     _hud.show_title(_save.get_best()).
   - show_win keeps the M1 signature in THIS run:
     show_win(time, shards, deaths, best). (The rank parameter
     arrives in M2-P2.)
   - The HUD's own _on_next_pressed stub (which showed "Level 2
     coming in M2") is REMOVED — NEXT is now driven by Main (item
     5). The NextButton's pressed signal must connect to an emit
     that Main listens to: add a new signal next_pressed and emit
     it from the button (Main connects it to _on_next_pressed).
     Keep the NextNoteLabel for the "All levels cleared!" text —
     add a method show_next_note(text: String) -> void that sets
     the label's text and makes it visible.
   - hud.tscn: reproduce the M1 hud.tscn EXACTLY (PlayBar, meter,
     world label, timer, hint, tutorial banner, toast, title
     screen, win screen, mute/pause buttons, pause label), then
     ADD under TitleScreen a LevelSelect Control with three rows:
     LevelButton_1 / LevelButton_2 / LevelButton_3 (Buttons, pill
     style, same StyleBoxFlat_pill as the M1 buttons) and
     LevelInfo_1 / LevelInfo_2 / LevelInfo_3 (Labels under each
     button showing best time / shards / rank, or "LOCKED").
     The buttons emit level_selected with their index (1, 2, 3).
     A locked level's button is disabled (disabled = true) and its
     info label reads "LOCKED".
   - Main (item 5) builds the levels array for show_title from
     SaveManager: for i in 1..3: {index i, name "Level %d",
     best get_best_for("level_%d"), rank get_rank(...),
     unlocked i <= unlocked_level}.

Do NOT change player_controller.gd, world_manager.gd, save_manager.gd,
levels.json, touch_controls.gd, audio_manager.gd, project.godot,
export_presets.cfg, scenes/level_1.tscn, scenes/player.tscn,
scenes/shard.tscn, scenes/chaser.tscn, scenes/rift_gate.tscn,
scenes/touch_controls.tscn. Never use `var x := dict.get(...)`. When
done, print a short summary. After this run, Level 1 must still play
exactly as in M1, Level 2 and Level 3 must boot from the title's
level buttons, and NEXT on a Level 1 win must load Level 2.

---

## M2-P2 — Missions + ranks display, HUD Void colours, audio third loop + new SFX (run after M2-P1 verifies)

Continue the Godot 4.7 SHIFTWORLDS project from M1 + M2-P0 + M2-P1.
These APIs already exist — do NOT change them, only use them:
WorldManager (3-world cycle, world_changed(world_name: String),
get_par(), checkpoint_reached), SaveManager (get_best_for,
set_best_for, get_rank, set_rank, get_missions, set_mission_done,
record_shard, get_shards_collected, unlocked_level), PlayerController,
Shard (void colours), Chaser (crossing: cross_telegraph,
sync_to_world, wake_x), RiftGate (entered), MovingPlatform
(set_active), TimedGate (window_opened, tick, window_closed,
on_world_changed), Main (class_name Main, static selected_level,
_phase_crashes counter, _par_time, _on_next_pressed, level_selected
handling), HUD (level select, show_win M1 signature, next_pressed
signal, show_next_note), TouchControls, AudioManager (M1 bool
set_world — THIS RUN replaces it). Frozen numbers: mission
conditions per the list below; rank thresholds Bronze finish /
Silver finish + all shards / Gold finish + all shards + time
strictly under par. Create these files, printing the COMPLETE
contents of each, fenced, with the file path as the header. Never a
diff.

1. scripts/missions.gd — NEW (class_name Missions extends
   RefCounted). Constructor: _init(save: SaveManager) -> void, keep
   the SaveManager in _save. Mission list (fixed launch set):
   - "shadow_collector": name "Shadow Collector", desc "Collect 5
     Underworld shards". Completes when the count of ids in
     _save.get_shards_collected() containing "_underworld_" reaches
     5.
   - "clean_run_2": name "Clean Run", desc "Finish Level 2 with no
     phase crash". Completes on a Level 2 win with phase_crashes
     == 0.
   - "beat_par_1": name "Beat the Clock", desc "Finish Level 1
     under par". Completes on a Level 1 win with time < 60.0.
   Methods: get_status() -> Array[Dictionary] (one entry per
   mission: {id, name, desc, done: bool}); check_shard() ->
   Array[String] (newly completed mission ids after a shard was
   collected — checks shadow_collector); check_win(level_id: String,
   time: float, phase_crashes: int) -> Array[String] (newly
   completed ids after a win — checks clean_run_2 and beat_par_1).
   A mission that is already done in the save never returns as
   newly completed twice. Newly completed ids are persisted with
   _save.set_mission_done(id) before returning. Return value is
   the list of ids completed by THIS call (empty when nothing new).
2. scripts/audio_manager.gd — COMPLETE rewrite (class_name
   AudioManager extends Node). Reproduce the M1 audio_manager.gd
   EXACTLY (pre-rendered SFX WAVs + pool of 4 players, first-input
   unlock, mute persisted via SaveManager, _make_music_stream
   builder, CROSSFADE_TIME 0.25, SILENT_DB -60.0, MIX_RATE 22050).
   Changes:
   - set_world(is_underworld: bool) becomes
     set_world(world_name: String) -> void. Keep the internal
     _underworld bool for compat (set it to world_name !=
     "overworld"), add _void: bool (world_name == "void").
   - A THIRD music loop: _music_void (AudioStreamPlayer, name
     "MusicVoid"), built by _make_music_stream with a slow low
     minor figure — frequencies [110.00, 130.81, 164.81, 130.81,
     98.00, 123.47, 146.83, 123.47], step_time 0.6, gain 0.22.
     _start_music plays all three loops; set_world crossfades so
     the ACTIVE world's loop is at 0.0 dB and the other two are at
     SILENT_DB (all three tweens in one parallel tween, same as M1
     did for two).
   - Two new SFX in the pre-rendered set: "tick" (short 1400 Hz
     blip, 0.06s — reuse the "click" synthesis with a lower gain)
     and "cross" (a 0.35s rising whoosh: reuse the "shift" synthesis
     with the frequency sweep reversed, 200 -> 900 Hz). Add both
     names to the SFX length table.
   - Keep play_sfx, set_muted, is_muted with their M1 signatures.
3. scripts/hud.gd + scenes/hud.tscn — COMPLETE rewrite of BOTH.
   Reproduce the M2-P1 hud.gd EXACTLY (level select, signals
   including level_selected and next_pressed, show_next_note,
   show_title(levels)). Changes:
   - set_meter(value: float, is_underworld: bool) becomes
     set_meter(value: float, world_name: String) -> void. Tint map:
     "overworld" -> GOLD (1.0, 0.847, 0.302), "underworld" ->
     VIOLET (0.68, 0.48, 1.0), "void" -> deep amber
     Color(1.0, 0.72, 0.0). World label text: "OVERWORLD" /
     "UNDERWORLD" / "VOID" in the same tint.
   - show_win(time: float, shards: int, deaths: int,
     best: Dictionary) becomes show_win(time: float, shards: int,
     deaths: int, best: Dictionary, rank: String = "",
     par: float = 60.0, new_best_rank: bool = false) -> void. It
     fills the time line as "TIME 41.2s (PAR 75.0s)" using the
     passed par; when rank is non-empty it shows a rank line
     "RANK: GOLD" (uppercased); when new_best_rank is true it also
     shows "NEW BEST RANK!" under the rank line.
   - show_title(levels: Array) also shows the three missions:
     add a MissionsBox under the level buttons with three Labels
     (MissionLine_1/2/3) reading e.g. "Shadow Collector — DONE" or
     "Shadow Collector — --". The levels array entries now also
     carry "missions": Array[Dictionary] — no, keep it simple: add
     a method set_missions(status: Array) -> void that Main calls
     after show_title; hud.tscn gains the three MissionLine labels
     (find_child by name, null-safe like every other lookup).
   - hud.tscn: reproduce the M2-P1 hud.tscn EXACTLY, then ADD:
     a WinRankLabel + WinNewBestLabel under WinBestLabel on the win
     screen, and the three MissionLine_1/2/3 labels on the title
     screen. Same chunky style (gold text, dark outline).
4. scripts/main.gd — COMPLETE rewrite. Reproduce the M2-P1 main.gd
   EXACTLY (class_name Main, static selected_level, chaser array,
   platforms/gates wiring, checkpoint toasts, per-level best/rank
   computation + set_rank, unlock-next-level, shard recording,
   _phase_crashes counter, _par_time, level select + NEXT, tutorial
   Level 1 only). Changes:
   - Missions: in _ready, create _missions: Missions =
     Missions.new(_save). In _on_shard_collected, after the M1/P1
     lines, call _missions.check_shard() and for each returned id
     show the toast "MISSION COMPLETE: <name>" (look the name up
     from _missions.get_status()) and play the "fanfare" SFX. In
     _on_win, after the rank is computed and saved, call
     _missions.check_win(level_id, _elapsed, _phase_crashes) and
     toast + fanfare each newly completed id the same way.
   - Audio: _on_world_changed(world_name) now calls
     _audio.set_world(world_name) with the STRING (not the bool).
     _on_meter_changed uses the world name for set_meter.
     _on_win calls _audio.set_world("overworld") with the string.
   - Timed-gate tick: connect each gate's tick signal to play the
     "tick" SFX (replacing the P1 "click" placeholder). Crossing
     telegraph: play the "cross" SFX (replacing the P1 "hiss"
     placeholder) alongside the "IT CROSSES!" toast.
   - Win screen call: _on_win now calls
     _hud.show_win(_elapsed, _shards_collected, _deaths, best,
     rank, _par_time, new_best_rank) where rank is the computed
     rank for this run and new_best_rank is true when set_rank
     actually improved the stored rank (compare get_rank before
     and after the set_rank call).
   - Title: after _hud.show_title(levels), call
     _hud.set_missions(_missions.get_status()).
   - Tutorial: UNCHANGED — Level 1 only, first play only, same
     markers/hints/verbs, same SKIP rule.

Do NOT change player_controller.gd, world_manager.gd, save_manager.gd,
levels.json, chaser.gd, shard.gd, rift_gate.gd, moving_platform.gd,
timed_gate.gd, touch_controls.gd, level_loader.gd, project.godot,
export_presets.cfg, scenes/level_1.tscn, scenes/level_2.tscn,
scenes/level_3.tscn, scenes/main.tscn, scenes/player.tscn,
scenes/shard.tscn, scenes/chaser.tscn, scenes/rift_gate.tscn,
scenes/moving_platform.tscn, scenes/timed_gate.tscn,
scenes/touch_controls.tscn. Never use `var x := dict.get(...)`. When
done, print a short summary.

---

## After M2-P2 verifies

Run the Q12–Q22 battery (spec docs/PHASE-2-SPEC-M2.md §5) plus the
Q0–Q11 M1 battery as a regression, fix failures with targeted
prompts, export web, update the itch draft, phone link to Detreck.
Phone verdict is the gate — headless green is not done.
