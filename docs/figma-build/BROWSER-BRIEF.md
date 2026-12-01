# SHIFTWORLDS UI Kit — browser-task brief (Figma web route)

**Why this route:** the Figma MCP Starter-plan quota is spent (verified
2026-11-12 ~21:35 EST: `get_metadata` returns "You've reached the Figma MCP
tool call limit"). `create_new_file` is blocked the same way, so the file must
be created in Figma web. The build scripts (`helpers.js`, `part-a/b/c.js`,
`run.py`) are ready for the MCP route when the allowance resets — this brief
is the manual fallback, not a replacement.

## Session

- Figma web, signed in as **whatever jones — jwhtever@gmail.com** (the account
  that owns the Blitz Shorts Levels UI Kit; the browser session is already
  signed in from the LEVELS PNG export task — do NOT sign in with any other
  account, do NOT create a new account).
- Read-only on every other file. Do NOT edit, rename, move, or delete anything
  in the Levels UI Kit or any other file. No purchases, no plan changes.

## Step 1 — Create the file

1. Open https://www.figma.com/files (or the Figma home) in the signed-in session.
2. Create a **new design file** named exactly: **SHIFTWORLDS — UI Kit**
3. Report back the file URL and the fileKey (the string between `/design/` and
   the next `/` in the URL). STOP and report if file creation fails — do not
   build frames into any other file.

## Step 2 — Build the 9 frames

- Font everywhere: **Inter** (Regular / Semi Bold / Extra Bold / Black as noted).
- All coordinates below are **frame-relative** (x,y inside the 960×540 frame),
  unless a canvas position is given. Frame canvas positions:
  `00 (0,0) 960×1080` · `01 (1080,0)` · `02 (2160,0)` · `03 (0,1200)` ·
  `04 (1080,1200)` · `05 (2160,1200)` · `06 (0,1860)` · `07 (1080,1860)` ·
  `08 (2160,1860)`. Frames 01–08 are 960×540; frame 00 is a 960×1080 spec sheet.
- Copy must be typed EXACTLY as written (including the double spaces in
  "SHARDS  0 / 3" and "TIME  48.2s   (PAR  60.0s)"). ASCII only — no arrow
  glyphs, no smart quotes, no ellipsis character (use "...").
- If one pass stalls, build in 3 passes and report per pass: A = frames 00–02,
  B = frames 03–05, C = frames 06–08. Never leave a half-built frame unnamed.

### 00 — Spec & Tokens (white bg, 960×1080)
- Title "SHIFTWORLDS — UI KIT" 44 Black #121017 at (40,32).
- Sub "Figma source of truth · game canvas 960×540 · Godot 4.7 · ASCII-only UI text" 20 Semi Bold #8A8A99 at (40,92).
- "COLORS — exact from hud.gd / world_manager.gd" 24 Extra Bold at (40,150).
- Swatch row 1 at y186, 136×88, radius 12, 3px #121017 outline, x = 40 + i*152:
  GOLD #FFD84D, PLAY GOLD #FFC733, TITLE GOLD #FFD140, VIOLET #AD7AFF,
  VOID AMBER #FFB800, PALE #FFF0B8. Name 15 Extra Bold at y284, hex 15 Medium grey at y306.
- Swatch row 2 at y330, same size: SKY #4FB0E8, UNDERWORLD #291452,
  VOID BG #0A080F, PANEL #1F1A2E, DEATH RED #FF5959, STATS #F0E6FA.
  Name at y428, hex at y450.
- "TYPE — INTER (FIGMA STAND-IN; GODOT USES ITS DEFAULT FONT)" 24 Extra Bold at (40,500).
  Lines: "DISPLAY 72 BLACK — SHIFTWORLDS" 28 Black at (40,536);
  "H1 54 EXTRA BOLD — LEVEL CLEARED!" 24 Extra Bold at (40,576);
  "BUTTON 32 / 26 / 22 EXTRA BOLD — PLAY · RESUME · NEXT" 20 Extra Bold at (40,612);
  "INFO 16 / 14 SEMI BOLD — mission lines, footer, hints" 18 Semi Bold grey at (40,646).
- "COMPONENTS" 24 Extra Bold at (40,700).
- PLAY pill: gold #FFC733 rect 150×56 radius 26, 4px cream #FFF5B8 border,
  hard shadow (0,5), label "PLAY" 26 Extra Bold #291405 centered, at (40,736).
- Dark pill: #1F1A2E rect 150×56 radius 16, 2px gold border, label "NEXT"
  22 Extra Bold #FFF0B8, at (210,736).
- Meter variants (track 240×24 #171421 @0.9, fill 234×18 at 65%): gold at
  (400,736) + label "OVERWORLD — gold" 16 Extra Bold at (660,738); violet at
  (400,768) + "UNDERWORLD — violet" at (660,770); amber #FFB800 at (400,800) +
  "VOID — amber" at (660,802). Note 13 Semi Bold grey at (400,830):
  "Meter 240×24 · fill 234×18 · drains 12.5/s UW · 25/s Void · refills 25/s OW".
- Rank chips 150×40 radius 20 at y856: BRONZE on #B36E17 at x40, SILVER on
  #8A8A99 at x210, GOLD on #FFC733 at x380 (labels 18 Extra Bold, white /
  white / #291405). Note at (560,866): "Bronze finish · Silver + all shards ·
  Gold + under par".
- Toast sample "MISSION COMPLETE: Shadow Collector" 28 Extra Bold #FFD140
  with dark outline at (40,916); note "(in-game 42px, center y196–254, shows
  0.65s)" at (40,950).
- "LEVEL ROW — RETURNING SAVE" 16 Extra Bold at (40,986); dark pill "Level 1"
  160×44 at (40,1012); "BEST 48.2s  3 SHARDS  GOLD" 16 Semi Bold at (220,1024).
- Rules 15 Extra Bold at (40,1062): "RULES — 2px gold border on dark pills ·
  4px cream border on PLAY · radius 16 pill / 26 play · PLAY shadow (0,5)".

### 01 — Title (canvas 1080,0)
- Sky rect #4FB0E8 (0,0,960,270); Underworld rect #291452 (0,270,960,270);
  scrim rect #0F0D1A @0.95 full frame; gold seam rect #FFD140 (0,266,960,8).
- Dashed-outline rect (40,40,880,140), 3px gold dash — label inside top-left
  13 Semi Bold grey at (56,52): "TITLE ART SLOT — Blender key art on approval
  (art/key-art-1920x1080.png). Do NOT paste art in."
- "SHIFTWORLDS" 72 Black #FFD140, dark outline, centered, y70–160.
- "One button flips the world." 22 Semi Bold #AD7AFF, centered, y164–196.
- PLAY pill: gold #FFC733 240×66 radius 26, 4px cream border, shadow (0,5),
  label "PLAY" 32 Extra Bold #291405, at (360,210).
- "NO RUNS YET" 18 Semi Bold #FFF0B8, centered, y284–310.
- Level buttons 160×44 radius 16 at y320, x = 130 / 310 / 490 / 670:
  "Level 1" dark pill (#1F1A2E, 2px gold border, 20 Extra Bold #FFF0B8);
  "Level 2/3/4" same shape at 55% opacity with grey #8A8A99 labels.
- Info labels 14 Semi Bold #FFF0B8 centered under each button at y368:
  "NO RUNS YET" (x210) / "LOCKED" (x390, x570, x750).
- Mission lines 14 Semi Bold #FFF0B8 left-aligned at x120, y418 / 438 / 458:
  "Shadow Collector — --", "Clean Run — --", "Beat the Clock — --".
- Footer "Game Off 2026  -  theme: SHIFT" 16 Semi Bold #AD7AFF, centered, y478–504.

### 02 — HUD (canvas 2160,0)
- Backdrop: sky #4FB0E8 full frame; ghosted Underworld platform #57308A @0.35
  rect (480,300,300,24) + top strip #A375F0 @0.35 (480,300,300,8);
  Overworld platform #F5BD3D rect (0,430,960,110) + top strip #FFED9E (0,430,960,12).
- Gold diamond (rotated square 28×28, #FFD140, 3px dark outline) at (700,380);
  Wren 32×32 dark square #121017 with 3px gold outline at (300,398), note
  "Wren 32×32" 12 Semi Bold grey at (300,374); violet circle 32×32 #AD7AFF
  at (820,398), note "chaser — glows when close" at (786,374).
- "SHARDS  0 / 3" 24 Extra Bold #FFF0B8 with dark outline at (24,12).
- Meter track #171421 @0.9 rect (360,16,240,24) radius 12; fill gold #FFD84D
  rect (363,19,152,18) radius 9 (65% of 234).
- "OVERWORLD" 18 Extra Bold #FFD84D centered at y44.
- Timer "0:00.0" 26 Extra Bold #FFF0B8 right-aligned to x936 at y8.
- Pills 16 Extra Bold #FFF0B8 (dark #1F1A2E, 2px gold border, radius 16):
  "PAUSE" 94×32 at (742,52); "MUTE" 90×32 at (846,52).
- Hint line "Z / Up / W  jump        Left / Right  move        SPACE  shift
  world        M  mute        P  pause" 16 Regular #FFE6B8 @0.8 at (24,470).
- Note 13 Semi Bold grey at (24,508): "Meter tint + world label change per
  world (see 00). Ghosted platform = the other world, 35% opacity."

### 03 — Pause (canvas 0,1200)
- Backdrop: sky #4FB0E8 @0.25 full frame + platform #F5BD3D @0.25
  (0,430,960,110); scrim #0D0A17 @0.78 full frame.
- "PAUSED" 48 Black #FFD140, dark outline, centered, y96–164.
- "RESUME" gold PLAY pill 240×58 (360,210), 26 Extra Bold #291405.
- "RESTART" dark pill 240×44 (360,286), 22 Extra Bold #FFF0B8.
- "TITLE" dark pill 240×44 (360,344), 22 Extra Bold #FFF0B8.
- "MUTE" dark pill 240×38 (360,402), 22 Extra Bold #FFF0B8.
- Note 13 Semi Bold grey at (360,452): "TITLE goes to the title screen —
  level select lives there."
- Note at (24,508): "Pause only in State.PLAY · tree.paused · UI stays live
  (Main is PROCESS_MODE_ALWAYS)."

### 04 — Level Complete (canvas 1080,1200)
- Backdrop #140D08 @0.93 full frame.
- "LEVEL CLEARED!" 54 Black #FFD140, dark outline, centered, y78–148.
- "TIME  48.2s   (PAR  60.0s)" 22 Semi Bold #FFF0B8, centered, y166–194.
- "SHARDS  3 / 3          DEATHS  0" 22 Semi Bold #F0E6FA, centered, y196–224.
- "BEST  48.2s" 20 Semi Bold #AD7AFF, centered, y230–256.
- "RANK: GOLD" 20 Extra Bold #FFD140, dark outline, centered, y258–284.
- "NEW BEST RANK!" 18 Extra Bold #FFF0B8, dark outline, centered, y286–310.
- "REPLAY" gold PLAY pill 140×50 (330,330), 22 Extra Bold #291405.
- "NEXT" dark pill 140×50 (510,330), 22 Extra Bold #FFF0B8.
- "Next: Level 2 — Crossed Paths" 18 Semi Bold #AD7AFF, centered, y392–420.
- Note at (24,508): "EXAMPLE — Level 1 Gold run: 3/3 shards + 48.2s under
  the 60s par. Rank chips on 00."

### 05 — Death / Phase Crash (canvas 2160,1200)
- Backdrop: sky #4FB0E8 @0.25 + platform #F5BD3D @0.25 (0,430,960,110);
  overlay #290D33 @0.85 full frame.
- "SHIFT CRASH!" 44 Black #FF5959, dark outline, centered, y220–300.
- "Respawning at checkpoint..." 18 Semi Bold #FFF0B8, centered, y320.
- "DEATHS  3" 16 Extra Bold #F0E6FA, centered, y352.
- Variant chips 140×40 radius 20, 2px #FF5959 border, #290D33 @0.9:
  "CAUGHT!" at (330,420), "FELL!" at (490,420), 16 Extra Bold #FF5959.
- Note at (24,508): "0.4s flash ONLY — fades itself out, never blocks input
  or respawn. No RETRY button by design (see UI-NOTES.md)."

### 06 — Tutorial Cards (canvas 0,1860)
- Backdrop: sky #4FB0E8 + platform #F5BD3D (0,430,960,110) + top strip #FFED9E.
- Header "TUTORIAL — 3 SUCCESS-GATED STEPS" 24 Extra Bold #121017 at (24,16);
  note 14 Semi Bold grey at (24,48): "Each step advances ONLY on success.
  No timers, no auto-advance."
- Three cards 460×98, #120D1C @0.88, radius 12, 2px gold border, at x250,
  y = 96 / 228 / 360. Each card: ">" 40 Extra Bold #FFD140 at left (258, y+2);
  verb 38 Extra Bold #FFD140 with dark outline at (306, y+2): MOVE / JUMP /
  SHIFT; hint 17 Semi Bold #F0E6FA centered at y+66: "Reach the glowing
  marker." / "Clear the gap in the floor." / "Shift, then grab the ghosted shard."
- Step chip 13 Extra Bold grey under each card at (250, y+104): "STEP 1 / 3"
  etc. SKIP pill 92×28 (dark pill, "SKIP" 14 Extra Bold #FFE6B8) at
  (620, y+102) on cards 2 and 3 ONLY.
- Note at (24,508): "SKIP appears from step 2 (allow_skip = step > 1).
  Banner is 460×98 at (250,84) in-game."

### 07 — Touch Controls (canvas 1080,1860)
- Backdrop: sky #4FB0E8; ghosted UW platform @0.35 (480,300,300,24);
  OW platform #F5BD3D (0,430,960,110) + top strip.
- Header "TOUCH CONTROLS — landscape-first" 24 Extra Bold #121017 at (24,16).
- Left cluster: dark circles 96×96 #1F1A2E with 2px gold border at (28,416)
  and (140,416); labels "<" / ">" 40 Extra Bold #FFF0B8 centered in each.
- "SHIFT" gold pill 116×88 radius 26, 4px cream border, shadow (0,5), label
  26 Extra Bold #291405, at (696,424).
- "JUMP" sky pill 116×104 radius 26, 4px cream border, shadow (0,5), label
  26 Extra Bold #291405, at (824,408).
- Pressed-state sample: "SHIFT — pressed" 116×48 #B36E17 radius 24 at
  (696,300), label 14 Extra Bold white centered; note "pressed = darker gold"
  at (824,312).
- Notes: "SHIFT is the biggest touch target — thumb-sized 116×88, gold." at
  (640,522); "touch-action:none — touch sticks without it (GDD §78). Buttons
  dispatch real InputEventAction." at (24,508).

### 08 — Missions & Ranks (canvas 2160,1860)
- Backdrop #0F0D1A full frame.
- Header "MISSIONS & LANTERN RANKS" 28 Black #FFD140 at (24,16).
- Three mission cards 560×80, dark panel (#1F1A2E, 2px gold border, radius 16),
  at x24, y = 64 / 156 / 248. Each: name 22 Extra Bold #FFF0B8 at (44, y+10);
  desc 16 Semi Bold #F0E6FA at (44, y+42); status "--" 20 Extra Bold grey at
  (520, y+26).
  - "Shadow Collector" / "Collect 5 Underworld shards"
  - "Clean Run" / "Finish Level 2 with no phase crash"
  - "Beat the Clock" / "Finish Level 1 under par"
- Right column at x620: "LANTERN RANKS" 20 Extra Bold #FFD140 at y64;
  "BRONZE — finish the level" 18 Extra Bold #B36E17 at y100;
  "SILVER — finish + all shards" 18 Extra Bold #8A8A99 at y132;
  "GOLD — finish + all shards + under par" 18 Extra Bold #FFC733 at y164;
  note "Ranks are per level." 13 Semi Bold grey at y196.
- Toast sample: "MISSION COMPLETE:" 20 Extra Bold #FFD140 at (620,240);
  "Shadow Collector" 20 Extra Bold #FFD140 at (620,268).
- "LEVELS — PAR / SHARDS" 20 Extra Bold #FFD140 at (24,352). Rows at
  y = 384 / 416 / 448 / 480, 18 Semi Bold: name at x24 (#FFF0B8),
  par at x560 (#F0E6FA, Extra Bold), shards at x700 (#FFD140, Extra Bold):
  - "Level 1 — The First Shift" / "PAR 60s" / "3 shards"
  - "Level 2 — Crossed Paths" / "PAR 75s" / "5 shards"
  - "Level 3 — The Void Opens" / "PAR 90s" / "7 shards"
  - "Level 4 — The Rift Gate" / "PAR 120s" / "9 shards"
- Note at (24,516): "Missions persist in the save. Toast fires on
  completion: \"MISSION COMPLETE: <name>\"."

## Step 3 — Verify and report

1. Zoom to fit and screenshot the full canvas; then screenshot each frame.
2. Report: file URL + fileKey, the 9 frame names (exact), and any frame that
   could not be completed and why.
3. If a frame's text overflows its box, shrink the font by 2px steps until it
   fits — never change the words.
4. Do NOT paste any image into the file (no key art — the TitleArt slot stays
   a dashed placeholder pending Detreck's verdict).
