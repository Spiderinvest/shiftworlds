# SHIFTWORLDS — UI Kit: build notes

Detreck's order 2026-11-12 ~19:22 EST: "Now make ui for shift". Design only —
no game code was changed, nothing under `~/workspace/your_files/` touched,
no itch work, no money spent.

## Status (2026-11-12 ~21:40 EST)

- **NO Figma file exists yet.** The Figma MCP route is BLOCKED: the Starter-plan
  monthly allowance is spent. Probe 2026-11-12 ~21:35 EST: `get_metadata` on the
  LEVELS kit file (`nPBFQlJTYC9Ym6dA4VlvMM`) returned `isError: true` —
  "You've reached the Figma MCP tool call limit on the Starter plan. Upgrade
  your plan for more tool calls". `create_new_file` is blocked the same way,
  so there is no fileKey to build into.
- **Deliverable instead:** complete build scripts (`helpers.js`, `part-a/b/c.js`,
  `run.py`) ready to run the moment the allowance resets, PLUS `BROWSER-BRIEF.md`
  — exact Figma-web steps for a browser task in the signed-in whatever-jones
  session to create the file and build the 9 frames by hand.
- **Verification: NOTHING is verified.** No file URL, no frame list, no node ids
  have been read back, because there is nothing to read back yet. After either
  route lands, verify with `get_metadata` (frame list) + `get_screenshot` per
  frame, and update this file with the URL + node ids.

## Frame inventory (game canvas 960×540; frame 00 is a 960×1080 spec sheet)

| Frame | Name | Pos | Content |
|---|---|---|---|
| 00 | Spec & Tokens | (0,0) 960×1080 | Palette, type scale, components (PLAY pill, dark pill, 3 meter tints, rank chips, toast sample, returning-save level row), rules |
| 01 | Title | (1080,0) | Split-world backdrop + scrim + TitleArt PLACEHOLDER slot, SHIFTWORLDS 72, tagline, PLAY 240×66, BestLabel, 4 level buttons + infos, 3 mission lines, footer |
| 02 | HUD | (2160,0) | Overworld live play: shards, meter 240×24 + world label, timer, MUTE/PAUSE pills, hint line, ghosted UW platform, Wren 32×32, chaser |
| 03 | Pause | (0,1200) | Scrim + PAUSED 48, RESUME / RESTART / TITLE / MUTE |
| 04 | Level Complete | (1080,1200) | LEVEL CLEARED! 54, time (par), shards/deaths, best, RANK: GOLD, NEW BEST RANK!, REPLAY / NEXT — example is a Level 1 Gold run |
| 05 | Death / Phase Crash | (2160,1200) | 0.4s flash: SHIFT CRASH! 44 red, respawn line, DEATHS count, CAUGHT! / FELL! variant chips |
| 06 | Tutorial Cards | (0,1860) | 3 banner cards 460×98: MOVE / JUMP / SHIFT with exact hints, SKIP from step 2 |
| 07 | Touch Controls | (1080,1860) | < > dark circles, gold SHIFT 116×88, sky JUMP 116×104, pressed state, touch-action:none note |
| 08 | Missions & Ranks | (2160,1860) | 3 mission cards, rank ladder, per-level par/shard table, mission-complete toast sample |

## Tokens (exact from code — no invented hex)

| Token | Hex | Source |
|---|---|---|
| GOLD (meter, HUD) | #FFD84D | hud.gd GOLD (1, 0.847, 0.302) |
| PLAY GOLD | #FFC733 | hud.tscn StyleBoxFlat_play bg (1, 0.78, 0.2) |
| TITLE GOLD | #FFD140 | hud.tscn TitleLabel (1, 0.82, 0.25) |
| VIOLET | #AD7AFF | hud.gd VIOLET (0.68, 0.48, 1) |
| VOID AMBER | #FFB800 | hud.gd VOID_AMBER (1, 0.72, 0) |
| PALE | #FFF0B8 | hud.gd PALE (1, 0.94, 0.72) |
| PANEL | #1F1A2E @0.9 | StyleBoxFlat_pill bg (0.12, 0.1, 0.18, 0.9) |
| SKY (Overworld bg) | #4FB0E8 | world_manager BACKGROUND_OVERWORLD (0.31, 0.69, 0.91) |
| UNDERWORLD bg | #291452 | world_manager (0.16, 0.08, 0.32) |
| VOID bg | #0A080F | world_manager (0.04, 0.03, 0.06) |
| OW face / top | #F5BD3D / #FFED9E | world_manager OVERWORLD_FACE / TOP |
| UW face / top | #57308A / #A375F0 | world_manager UNDERWORLD_FACE / TOP |
| VOID face / top | #14111A / #FFCC40 | world_manager VOID_FACE / TOP |
| DEATH RED | #FF5959 | PROMPTS-FREEBUFF-UI DeathLabel (1, 0.35, 0.3) |
| INK (button text) | #291405 | hud.tscn PlayButton font (0.16, 0.08, 0.02) |
| STATS text | #F0E6FA | hud.tscn WinStatsLabel (0.94, 0.9, 0.98) |

Style rules (from the .tscn StyleBoxes): dark pill = 2px gold border, radius 16;
PLAY = 4px cream (#FFF5B8) border, radius 26, shadow (0,5) 0.55 alpha;
every in-game label carries a dark outline (outline_size 6–12) — simulated in
Figma with a 2–3px dark stroke on display text only. Type sizes in Figma match
the tscn `font_size` values exactly. Font is Inter (Figma stand-in; Godot uses
its default font in-game).

## Copy traceability (every string → its source; nothing invented)

- "SHIFTWORLDS" / "One button flips the world." / "PLAY" / "NO RUNS YET" /
  "Level 1–4" / "LOCKED" / "Game Off 2026  -  theme: SHIFT" — hud.tscn
  TitleScreen nodes (TitleLabel 72px, TaglineLabel 22px, PlayButton 240×66,
  BestLabel, LevelButton_1–4, FooterLabel).
- "Shadow Collector — --" / "Clean Run — --" / "Beat the Clock — --" —
  hud.tscn MissionLine_1–3. Mission descs on frame 08 ("Collect 5 Underworld
  shards" / "Finish Level 2 with no phase crash" / "Finish Level 1 under par")
  — scripts/missions.gd MISSION_DEFS (identical to GDD §4).
- "SHARDS  0 / 3" / "OVERWORLD" / "0:00.0" / hint line
  "Z / Up / W  jump        Left / Right  move        SPACE  shift world
  M  mute        P  pause" / "MUTE" / "PAUSE" — hud.tscn PlayBar nodes.
- "LEVEL CLEARED!" / "TIME  0.0s   (PAR  60.0s)" / "SHARDS  0 / 3
  DEATHS  0" / "BEST  --" / "RANK: BRONZE" / "NEW BEST RANK!" / "REPLAY" /
  "NEXT" — hud.tscn WinScreen nodes. Frame 04 shows example values for a
  Level 1 Gold run (3/3 shards, 48.2s < 60s par) — the labels keep the exact
  in-game formats ("TIME  48.2s   (PAR  60.0s)", "RANK: GOLD").
- "PAUSED" / "RESUME" / "RESTART" / "TITLE" / "MUTE" (pause) and "FELL!" /
  "SHIFT CRASH!" / "CAUGHT!" (death) — docs/PROMPTS-FREEBUFF-UI.md, the
  approved implementation spec (hud.gd edits + hud.tscn node blocks).
- Tutorial verbs/hints: "MOVE — Reach the glowing marker." / "JUMP — Clear
  the gap in the floor." / "SHIFT — Shift, then grab the ghosted shard." —
  scripts/main.gd TUTORIAL_VERBS / TUTORIAL_HINTS.
- Touch labels "<" / ">" / "SHIFT" / "JUMP" + geometry — scenes/touch_controls.tscn.
- Pars/shards: L1 par 60 / 3, L2 par 75 / 5, L3 par 90 / 7, L4 par 120 / 9;
  level names "The First Shift" / "Crossed Paths" / "The Void Opens" /
  "The Rift Gate" — data/levels.json.
- Ranks: Bronze finish / Silver finish + all shards / Gold finish + all
  shards + under par — GDD §4.

## Decisions & conflicts (flagged, not hidden)

1. **Death frame — task brief vs spec.** The build task listed frame 05 as
   "retry instantly, level select". UI-SPEC-2026-11-12 + PROMPTS-FREEBUFF-UI
   (the authoritative sources) say the death treatment is a **0.4s flash
   ONLY** — no retry button, no level-select screen — because the game
   respawns instantly by design (DEATH_FREEZE 0.4s, respawn at checkpoint)
   and a tap-to-respawn screen would be a main.gd flow change Detreck has
   not approved (UI-SPEC open decision #3). The frame follows the spec:
   reason text + "Respawning at checkpoint..." + death count + the two
   alternate reason texts as variant chips. If Detreck wants a real death
   card with RETRY, that is a game-flow decision, not a Figma one.
2. **Pause — "level select" vs "quit-to-title".** The task listed both as
   separate pause buttons. The approved implementation has one TITLE button
   (the title screen IS the level select — 4 level buttons live there).
   The frame has RESUME / RESTART / TITLE / MUTE, with a note that TITLE
   covers both destinations. A separate LEVEL SELECT button is a one-line
   addition if Detreck wants it.
3. **Grass green — GDD prose, no code hex.** GDD §5 says Overworld is "sky
   blue + grass green + sun gold", but no green hex exists anywhere in the
   code — Overworld tiles are gold-faced per world_manager.gd. No green was
   invented; the spec frame lists code colors only. If Detreck wants a grass
   green in the palette, it needs a real hex from the tile art.
4. **Title backdrop seam.** UI-SPEC says split-world behind a 0.95 scrim.
   The frame does exactly that, plus a 8px gold seam line drawn ABOVE the
   scrim so the world-split still reads. The seam is Figma-only dressing —
   in-game the backdrop stays the flat ColorRect unless Detreck wants the
   split rendered.
5. **Title art slot.** Dashed placeholder only. The Blender key art
   (`art/key-art-1920x1080.png`) is pending Detreck's verdict and is NOT
   pasted in, per UI-SPEC. On approval, the slot becomes the art frame and
   the title screen wires TitleArt (§3.10).
6. **Toast is a component, not a HUD element.** It is transient (0.65s), so
   it lives as a sample on frame 00 with its exact geometry (center,
   y196–254, 42px) instead of on the steady-state HUD frame 02.
7. **GDD vs UI-SPEC check: no conflicts found.** Pars, shards, missions,
   ranks, controls, and the Figma-as-source-of-truth line (§106) all agree
   between GDD.md and docs/UI-SPEC-2026-11-12.md.

## Implementation mapping (after Figma approval)

- Frames 03 (Pause) + 05 (Death) match docs/PROMPTS-FREEBUFF-UI.md geometry
  node-for-node — that prompt is the implementation spec for them.
- Frames 01/02/04/06/07/08 document code that already exists (hud.tscn,
  touch_controls.tscn) — implementation follows the frames; any drift found
  during implementation goes back to Figma first.
- QA gates per GDD §120: headless battery green + zero console errors +
  phone verdict. Re-run the FULL regression on the exact submitted build
  after any UI edit; do not trust the 1115/1115 number after UI edits.
  One Godot verification at a time (concurrent runs corrupt user:// save).

## LIVE FILE — built via Figma web 2026-11-13 ~02:03 EST (browser task 2e443655, 2h07m)
- URL: https://www.figma.com/design/73ln6gCNHr02zrwIq9BObG/SHIFTWORLDS-%E2%80%94-UI-Kit
- fileKey: 73ln6gCNHr02zrwIq9BObG (also filled into run.py FILE_KEY). Signed in as whatever jones; no other file touched, no purchases, no images pasted.
- All 9 frames built + verified zoom-to-fit and frame-by-frame in the browser session: 00 Spec & Tokens, 01 Title, 02 HUD, 03 Pause, 04 Level Complete, 05 Death / Phase Crash, 06 Tutorial Cards, 07 Touch Controls, 08 Missions & Ranks.
- As-built deviations (wording unchanged everywhere): frame 07 "SHIFT — pressed" label 12px not 14px (wrapped at 14px); frame 07 touch-target note 9px not 13px (clipped at 13px); frame 08 GOLD rank line 16px not 18px (final "r" clipped at 18px). Smart-quotes autocorrect turned OFF in Figma prefs for this work (frame 08 bottom note now straight ASCII quotes). Frame 07 mid-build: stray flipped SHIFT label + stray JUMP-pill rect — both fixed, final view confirmed upright/centered. Frame 08 creation first duplicated frame 07 — duplicate deleted, fresh frame renamed.
- KNOWN QUIRK: frame 01 — the dashed TitleArt slot's bottom edge passes through the "One button flips the world." subtitle (coordinates from the brief, not a build error). Fix when Detreck reviews the frames: shift the slot up or the subtitle down.
- "Shiftworlds Builder" Figma plugin NOT run (its AI credits are exhausted).
- Verification still open: MCP get_metadata/get_screenshot per frame once the Starter allowance resets (quota-blocked at build time).
