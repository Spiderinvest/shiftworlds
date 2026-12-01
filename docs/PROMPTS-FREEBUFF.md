# SHIFTWORLDS — FreeBuff web prompts (SELF-CONTAINED, paste as TEXT)

The web model has NO file access — it cannot read the spec. Every prompt
below inlines everything the model needs: frozen numbers, the exact file
list, the frozen API contracts, and the Level 1 layout. Copy each prompt
verbatim into a NEW FreeBuff chat message (one prompt per run, in order).
Model: GLM if offered, else the free default (Freebuff 1.5 Balanced).
Nothing bought. After each run, verify the returned files exist on disk
(grep/mtime) before sending the next prompt.

## Shared rules for every prompt (also stated inside each prompt)

- Godot 4.7, GDScript only. No C#, no plugins, no external assets.
- All art is code-drawn (32x32 sprites, drawn in code or from
  generated textures). All audio is synthesized (AudioStreamGenerator).
- NEVER use `var x := dict.get(...)` or `:=` on any call that returns
  Variant — declare the type explicitly (`var x: Variant = ...`).
  Variant inference is treated as an error in this project.
- Programmatic input uses `Input.action_press(action)` /
  `Input.action_release(action)` — `Input.parse_input_event` does NOT
  update `Input.is_action_pressed`.
- Return the COMPLETE contents of every file you create or change,
  fenced in code blocks with the file path as the header. Never a diff,
  never "the rest is unchanged".
- Style: chunky, bright, playful UI — thick outlines, pill buttons with
  depth, saturated per-element colors. Gold is the hero color
  (Overworld), violet is the Underworld. Hero look: gold helmet, black
  dreads.

## Frozen numbers (all prompts)

Viewport 960x540. Tile/sprite 32x32. Player move 220 px/s. Jump
velocity -520, gravity 1400. Coyote 0.1s, jump buffer 0.1s. Shift meter
max 100, drains 12.5/s in Underworld, refills 25/s in Overworld. Meter
empty in Underworld = forced shift back (no death). Shifting into solid
ground in the target world = PHASE CRASH death. Chaser 60 px/s,
Underworld only, touch = death. Level 1: 3 shards (2 Overworld,
1 Underworld-only), par time 60s, checkpoint = level start.

## Frozen input actions (project.godot)

move_left (Left, A), move_right (Right, D), jump (Z, Up, W),
shift (Space), pause (P), mute (M).

## Frozen API contracts (later prompts rely on these exact names)

- SaveManager (class_name SaveManager, extends RefCounted):
  load_save() -> Dictionary; save_game(data: Dictionary) -> void;
  default_save() -> Dictionary; get_best() -> Dictionary
  {time: float, shards: int, deaths: int};
  set_best(time: float, shards: int, deaths: int) -> void;
  get_settings() -> Dictionary {muted: bool, tutorial_seen: bool};
  save_settings(settings: Dictionary) -> void.
  Path: user://shiftworlds.save.v1. Boot sanitizer: validate and coerce
  every field, drop unknown keys, persist the repair.
- WorldManager (class_name WorldManager, extends Node2D): signals
  world_changed(is_underworld: bool), meter_changed(value: float),
  phase_crash, forced_shift; vars is_underworld: bool, meter: float;
  methods shift() -> void, is_solid_at(tile: Vector2i,
  world: String) -> bool; consts METER_MAX = 100.0, DRAIN = 12.5,
  REFILL = 25.0.
- PlayerController (class_name PlayerController, extends
  CharacterBody2D): signals died(reason: String), jumped; consts
  SPEED = 220.0, JUMP_VELOCITY = -520.0, GRAVITY = 1400.0; var
  alive: bool; methods respawn(pos: Vector2) -> void,
  get_tile_pos() -> Vector2i.
- Main (scripts/main.gd, on the Main node): states TITLE, PLAY, WIN;
  methods _start_game(), _on_death(reason: String), _on_win(),
  _restart().
- Shard (class_name Shard, extends Area2D): signal collected(shard);
  var world: String; method setup(pos: Vector2, world: String) -> void.
- Chaser (class_name Chaser, extends Area2D): signal caught; const
  SPEED = 60.0; methods activate() -> void, freeze() -> void,
  fade_out() -> void.
- RiftGate (class_name RiftGate, extends Area2D): signal entered.
- HUD (class_name HUD, extends CanvasLayer): methods
  set_meter(value: float, is_underworld: bool) -> void,
  set_shards(got: int, total: int) -> void, set_timer(t: float) -> void,
  show_toast(text: String) -> void,
  show_win(time: float, shards: int, deaths: int, best: Dictionary)
  -> void, show_title(best: Dictionary) -> void.
- TouchControls (class_name TouchControls, extends CanvasLayer):
  static func should_show() -> bool; buttons dispatch REAL Input
  actions (Input.action_press / action_release).
- AudioManager (class_name AudioManager, extends Node): methods
  play_sfx(sfx_name: String) -> void, set_muted(m: bool) -> void,
  set_world(is_underworld: bool) -> void. SFX names: "shift", "jump",
  "shard", "hiss", "crash", "fanfare", "click".

## Level 1 layout (all prompts — the model designs nothing here)

Grid 30 wide x 17 tall, tile 32. Positions are TILE coords (col, row),
origin top-left; code converts with *32 (+16 to center a sprite).
Legend: "#" = solid, "." = empty. Every row must be exactly 30 chars.

- player_spawn [2, 13]; checkpoint [2, 13]; gate [28, 13];
  chaser_spawn [16, 13].
- Shards: [8, 12] overworld; [15, 12] overworld; [22, 10] underworld.
- Overworld rows: rows 0-9 all "." except row 10 = 18x".", "#",
  6x".", "###", 2x"." (a 4-tall wall at x=18 plus a platform at
  x=25-27). Rows 11, 12, 13 = 18x".", "#", 11x"." (the wall at x=18,
  4 tall total with row 10 — too tall to jump over, so the player MUST
  shift to pass it). Rows 14, 15, 16 = 11x"#", 2x".", 17x"#" (ground
  with a 2-tile gap at x=11-12 — the jump tutorial gap).
- Underworld rows: rows 0-10 all "." except row 11 = 20x".", 5x"#",
  5x"." (a platform at x=20-24 holding the Underworld shard).
  Rows 12, 13 all ".". Rows 14, 15, 16 = 30x"#" (solid ground under
  the Overworld gap, so the player can shift across it).

---

## P0 — Scaffold (run first)

You are building a Godot 4.7 game called SHIFTWORLDS (Game Off 2026,
theme SHIFT): a 2D platformer where one button flips the world between
a bright Overworld and a shadow Underworld. GDScript only, Godot 4.7
syntax. You have no file access — everything you need is in this
prompt. Create exactly these files, and print the COMPLETE contents of
each one, fenced, with the file path as the header. Never a diff.

1. project.godot — Godot 4.7. Viewport 960x540, stretch mode
   canvas_items, aspect expand. Input actions: move_left (Left, A),
   move_right (Right, D), jump (Z, Up, W), shift (Space), pause (P),
   mute (M). Main scene res://scenes/main.tscn. Rendering method
   gl_compatibility (web).
2. export_presets.cfg — web preset, 960x540, HTML export.
3. data/levels.json — Level 1 exactly per the layout in this prompt:
   name "Level 1 — The First Shift", width 30, height 17, tile 32,
   player_spawn [2, 13], checkpoint [2, 13], gate [28, 13],
   chaser_spawn [16, 13], shards [{pos [8, 12], world "overworld"},
   {pos [15, 12], world "overworld"}, {pos [22, 10], world
   "underworld"}], and the "overworld" and "underworld" grids built
   from the run-length specs in this prompt (verify every row is
   exactly 30 characters; "#" solid, "." empty).
4. scripts/save_manager.gd — class_name SaveManager extends
   RefCounted, save path user://shiftworlds.save.v1, with exactly this
   API: load_save() -> Dictionary, save_game(data: Dictionary) ->
   void, default_save() -> Dictionary, get_best() -> Dictionary
   {time: float, shards: int, deaths: int}, set_best(time: float,
   shards: int, deaths: int) -> void, get_settings() -> Dictionary
   {muted: bool, tutorial_seen: bool}, save_settings(settings:
   Dictionary) -> void. Boot sanitizer in load_save(): validate and
   coerce every field to its expected type, drop unknown keys, and
   persist the repair with save_game(). A corrupt save file (garbage
   bytes) must never crash boot — return defaults instead.

Style: chunky, bright, playful UI when you touch UI; gold is the hero
color, violet is the Underworld. Never use `var x := dict.get(...)` —
declare `var x: Variant = ...` instead; Variant inference is an error
here. No gameplay, no scenes yet. When done, print a short summary of
the files you created.

---

## P1 — Player + SHIFT (run after P0 verifies on disk)

Continue the Godot 4.7 SHIFTWORLDS project from P0. The scaffold
already exists with exactly this API — do NOT change it, only use it:
SaveManager (load_save, save_game, default_save, get_best, set_best,
get_settings, save_settings; path user://shiftworlds.save.v1) and
data/levels.json (Level 1: 30x17 grids, player_spawn [2, 13],
checkpoint [2, 13], gate [28, 13], chaser_spawn [16, 13], shards at
[8, 12] overworld, [15, 12] overworld, [22, 10] underworld; "#"
solid, "." empty). Viewport 960x540, tile 32. Input actions:
move_left (Left, A), move_right (Right, D), jump (Z, Up, W),
shift (Space), pause (P), mute (M). Frozen numbers: move 220 px/s,
jump -520, gravity 1400, coyote 0.1s, jump buffer 0.1s, meter max 100,
drain 12.5/s in Underworld, refill 25/s in Overworld, crossfade 0.25s,
ghost opacity 35%. Create these files, printing the COMPLETE contents
of each, fenced, with the file path as the header. Never a diff.

1. scripts/player_controller.gd — class_name PlayerController
   extends CharacterBody2D. Signals died(reason: String), jumped.
   Consts SPEED = 220.0, JUMP_VELOCITY = -520.0, GRAVITY = 1400.0.
   Var alive: bool. Methods respawn(pos: Vector2) -> void,
   get_tile_pos() -> Vector2i. Move left/right from the input
   actions, jump with coyote time 0.1s and jump buffer 0.1s. The
   player sprite is 32x32, code-drawn (gold helmet, black dreads —
   the hero look), built in code in _ready (no external art).
2. scripts/world_manager.gd — class_name WorldManager extends
   Node2D. Signals world_changed(is_underworld: bool),
   meter_changed(value: float), phase_crash, forced_shift. Vars
   is_underworld: bool, meter: float. Consts METER_MAX = 100.0,
   DRAIN = 12.5, REFILL = 25.0. Methods shift() -> void,
   is_solid_at(tile: Vector2i, world: String) -> bool. On shift:
   0.25s crossfade, inactive world ghosted at 35% opacity, only the
   active world's tiles are solid (use two TileMapLayer nodes — one
   per world — and toggle their collision), meter drains only in
   Underworld and refills only in Overworld, at 0 in Underworld
   force a shift back to Overworld (emit forced_shift, NO death).
   After every shift, check whether the player overlaps a solid
   tile in the new active world; if so emit phase_crash.
3. scenes/player.tscn + scenes/level_1.tscn — player.tscn is a
   CharacterBody2D with player_controller.gd attached, 32x32
   CollisionShape2D, code-drawn sprite. level_1.tscn contains the
   Main/World root with two TileMapLayers built from
   data/levels.json (Overworld layer gold/bright tiles, Underworld
   layer violet/dark tiles), the player instance at player_spawn,
   and the WorldManager.
4. scripts/main.gd — on the Main node. States TITLE, PLAY, WIN.
   Methods _start_game(), _on_death(reason: String), _on_win(),
   _restart(). TITLE shows the title screen (placeholder text is
   fine — the real title UI comes in P3); PLAY runs the level;
   _on_death respawns the player at the checkpoint instantly;
   _on_win shows a placeholder win state. Wires WorldManager
   signals (world_changed, phase_crash, forced_shift) and the
   player's died signal.

Do NOT change save_manager.gd, levels.json, or project.godot. Never
use `var x := dict.get(...)` — declare `var x: Variant = ...`.
Programmatic input uses Input.action_press / action_release, never
Input.parse_input_event. When done, print a short summary.

---

## P2 — Shards, chaser, gate, win/lose (run after P1 verifies)

Continue the Godot 4.7 SHIFTWORLDS project from P0+P1. These APIs
already exist — do NOT change them, only use them: PlayerController
(SPEED 220, JUMP_VELOCITY -520, GRAVITY 1400, died(reason), jumped,
respawn(pos), get_tile_pos(), alive), WorldManager (shift(),
is_solid_at(tile, world), is_underworld, meter, world_changed,
meter_changed, phase_crash, forced_shift), SaveManager (load_save,
save_game, get_best, set_best, get_settings, save_settings),
data/levels.json (shards [8, 12] overworld, [15, 12] overworld,
[22, 10] underworld; gate [28, 13]; chaser_spawn [16, 13]; checkpoint
[2, 13]), Main (TITLE/PLAY/WIN, _start_game, _on_death, _on_win,
_restart). Frozen numbers: chaser speed 60 px/s, Underworld only,
touch = death; par time 60s; death = 0.4s freeze then instant
respawn at checkpoint. Create these files, printing the COMPLETE
contents of each, fenced, with the file path as the header. Never a
diff.

1. scripts/shard.gd + scenes/shard.tscn — class_name Shard extends
   Area2D. Signal collected(shard). Var world: String. Method
   setup(pos: Vector2, world: String) -> void. 32x32, code-drawn
   (gold diamond in Overworld, violet in Underworld), spins and
   bobs. Collect on touch: emit collected, play a chime (call
   AudioManager if it exists — it does not yet, so emit the signal
   and let Main play the sound in P3; do NOT invent an audio API).
   The Underworld shard is only collectible while the Underworld is
   active (ghosted and non-collectible otherwise).
2. scripts/chaser.gd + scenes/chaser.tscn — class_name Chaser
   extends Area2D. Signal caught. Const SPEED = 60.0. Methods
   activate() -> void, freeze() -> void, fade_out() -> void. Shadow
   blob, 32x32, code-drawn. Spawns at chaser_spawn once the player
   first enters the Underworld. Drifts toward the player at 60 px/s
   while Underworld is active; freezes when Overworld is active;
   fades out (and despawns) if the player stays in the Overworld
   for 3s. Touch = emit caught (Main turns it into a death).
3. scripts/rift_gate.gd + scenes/rift_gate.tscn — class_name
   RiftGate extends Area2D. Signal entered. Always reachable;
   entering it = win: emit entered (Main shows the win screen and
   saves the best via SaveManager.set_best).
4. Death handling in main.gd — extend the Main from P1 (print the
   COMPLETE new main.gd): on phase_crash show toast "PHASE CRASH!",
   on chaser caught show toast "CAUGHT!", 0.4s freeze, instant
   respawn at the checkpoint, death counter +1. Wire the three
   shards, the chaser, and the gate into level_1.tscn (print the
   COMPLETE new level_1.tscn): shards at their levels.json
   positions, chaser at chaser_spawn (hidden until first Underworld
   entry), gate at [28, 13]. Win screen shows time / shards /
   deaths / best, with REPLAY and NEXT buttons (NEXT is a stub in
   M1 — it shows "Level 2 coming in M2").

Do NOT change player_controller.gd, world_manager.gd, or
save_manager.gd. Never use `var x := dict.get(...)`. When done,
print a short summary.

---

## P3 — HUD, touch, audio, tutorial (run after P2 verifies)

Continue the Godot 4.7 SHIFTWORLDS project from P0–P2. These APIs
already exist — do NOT change them, only use them: PlayerController,
WorldManager (meter, world_changed, phase_crash, forced_shift),
Shard (collected), Chaser (caught), RiftGate (entered), SaveManager
(get_best, set_best, get_settings, save_settings), Main (TITLE/PLAY/
WIN, _start_game, _on_death, _on_win, _restart). Frozen numbers:
meter max 100; crossfade 0.25s; ghost 35%; par time 60s. Tutorial is
3 success-gated steps on first play only. Create these files,
printing the COMPLETE contents of each, fenced, with the file path
as the header. Never a diff.

1. scripts/hud.gd + scenes/hud.tscn — class_name HUD extends
   CanvasLayer. Methods set_meter(value: float,
   is_underworld: bool) -> void, set_shards(got: int, total: int)
   -> void, set_timer(t: float) -> void, show_toast(text: String)
   -> void, show_win(time: float, shards: int, deaths: int,
   best: Dictionary) -> void, show_title(best: Dictionary) -> void.
   Shift meter bar top center (gold in Overworld, violet in
   Underworld), shards 0/3 top left, timer top right, mute button
   top right corner, pause button. Chunky bright style: thick
   outlines, pill buttons, saturated colors.
2. scripts/touch_controls.gd + scenes/touch_controls.tscn —
   class_name TouchControls extends CanvasLayer. Static func
   should_show() -> bool (true when
   DisplayServer.is_touchscreen_available() or on mobile/web
   touch). Buttons: Left, Right, JUMP, SHIFT (gold, thumb-sized).
   Buttons dispatch REAL Input actions (Input.action_press /
   Input.action_release) — never direct function calls — so the same
   code path serves keyboard and touch. The canvas has
   touch-action none.
3. scripts/audio_manager.gd — class_name AudioManager extends
   Node. Methods play_sfx(sfx_name: String) -> void,
   set_muted(m: bool) -> void, set_world(is_underworld: bool) ->
   void. SFX synthesized with AudioStreamGenerator (no audio
   files): "shift" whoosh, "jump" blip, "shard" chime, "hiss"
   chaser, "crash" thud, "fanfare" gate, "click" UI. Music: two
   simple looping tone patterns (bright major / shadow minor)
   crossfaded on shift. Mute persisted via SaveManager settings.
   First-tap audio unlock (web audio policy — start audio on the
   first input event).
4. Tutorial in main.gd — extend Main (print the COMPLETE new
   main.gd): 3 success-gated steps on first play only (skip if
   SaveManager settings say tutorial_seen): Step 1 "MOVE — reach
   the glowing marker" (marker at tile [6, 13]), Step 2 "JUMP —
   clear the gap" (the 2-tile gap at x=11-12), Step 3 "SHIFT — grab
   the ghosted shard" (the Underworld shard at [22, 10]). Arrow +
   glow + big verb; a step only completes on success; a small SKIP
   link appears after Step 1. Mark tutorial_seen in settings when
   done or skipped.
5. Title screen in main.gd — "SHIFTWORLDS", "One button flips the
   world.", big gold PLAY button (one tap → live play), best-time
   line from SaveManager.get_best() when a save exists, mute button.

Do NOT change player_controller.gd, world_manager.gd, chaser.gd,
shard.gd, or rift_gate.gd. Never use `var x := dict.get(...)`.
When done, print a short summary.

---

## After P3 verifies

Run the Q0–Q11 battery (spec §5), fix failures with targeted
prompts, export web, itch draft, phone link to Detreck. Phone
verdict is the gate — headless green is not done.
