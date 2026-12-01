# SHIFTWORLDS — Phase 4 Spec: M4 catch-up (DRAFT — awaiting Detreck's tap)

**Status:** DRAFT, written 2026-11-15 ~16:30 EST. NOT a build order until Detreck
taps it. The 15-minute work loop does not invent the feature list and does not
send an unscoped FreeBuff build — this draft is the list for him to approve,
change, or replace.

**Why this exists:** 2026-11-15 ~15:23 EST Detreck asked for a status update on
the game-jam game and ordered three days' worth of features added, saying three
days' worth had been missed.

## Honest status first

The game is AHEAD of its GDD schedule, not behind it.

- v0.3.1 live on the itch draft (project 5340389, DRAFT): M3 complete
  (Level 4 "The Rift Gate", particles, screen shake, world crossfade,
  checkpoint pass-over), full regression 1151/1151 green, pause panel +
  0.4s death flash, web export verified, phone link sent.
- GDD §8 scheduled M3 for Nov 23–27. It finished Nov 12. The Nov 13–15
  "quiet" days were the 15-minute loop ticking with nothing left to build:
  every later step was gated on Detreck (phone verdict, public GitHub repo,
  key-art verdict), not on missing build work. The loop's checkpoint
  (work-loop-state.md, ticks Nov 13–15) records quiet tick after quiet tick.
- Deadline unchanged: Game Off 2026 closes Dec 1, 2026, 13:37 PST
  (16:37 EST). Submit target Nov 30. Detreck's finish line ~Nov 21.
  Three catch-up days (Nov 16–18) still land before Nov 21.

## The three days (one feature-day each)

### Day 1 — Key-art wiring (M3-P2, already specced)
- Wire the finished Blender key art (`art/key-art-1920x1080.png`) into the
  title screen + itch cover, per M3 spec §3.10.
- GATE: only if Detreck approves the key art. It was sent Nov 11 ~10:20 EST;
  no verdict yet. If he says no, Day 1 becomes: fix the Q14 float-dwell
  flake (currently "watch only") + full regression re-run on the exact
  submitted build.
- Verified: CHANGELOG 0.3.0 — "Key art: pending Detreck's verdict (not
  wired in this version)."

### Day 2 — Mission rotation + a Level 4 mission
- Extend `scripts/missions.gd` — today it holds "the three fixed launch
  missions" only (verified on disk 2026-11-15). Add rotation (a fresh set
  cycles in) and one Level 4 mission.
- FLAG: the M3 cut list explicitly excluded "new missions or a Level 4
  mission; mission rotation" from M3. This day is Detreck's override of
  that cut — his Nov 15 order is the authority, recorded here so the
  override is deliberate, not accidental.

### Day 3 — Lantern Rank cosmetics (GDD §3.7, the one unbuilt formula point)
- GDD §3 point 7 ("spend changes play"): collecting a world's shards
  unlocks that world's Lantern Ranks — cosmetic lantern colors + trail
  effects. Ranks per level (Bronze → Silver → Gold) and the ranks display
  already exist (M2-P2); the cosmetic reward does not — grep of
  `scripts/` + `scenes/` on 2026-11-15 finds no lantern-color or trail
  code (only chaser wisps). Build the cosmetic unlock + equip, wired to
  the existing rank data, persisted in the save.
- This is the last GDD §3 formula point with no implementation behind it.

## Explicitly NOT in M4 (GDD §8 cut wall stands)
Level 5+; currency shop; daily objectives; leaderboards; multiplayer;
paid anything; new chaser types beyond the two that exist; any gravity
change in the Void; a new Blender render (key art is done — Day 1 is
wiring only). Anything here needs a separate tap from Detreck.

## Already closed — do not re-do
- Level 4's 5-wide pit: the Q23–Q32 battery caught it Nov 12 and the fix
  is in (fix log: platform pit reworked; Q26/Q27 load-bearing PASS).
  Do not treat it as a catch-up item.
- Tutorial (3 success-gated steps), missions display, ranks display,
  audio loops + SFX, touch controls: all verified in the v0.3.1 build.

## Verification gates (each day, same as M1–M3)
Headless regression on the box (full suite, 0 FAIL) → web export →
Chromium play check (0 console errors) → itch DRAFT update (never
publish) → fresh phone link. Phone verdict is the gate for calling any
day done — headless green is not done.

## Gates that stay open regardless of M4
1. Detreck creates the public GitHub repo himself (connected GitHub App
   cannot create repos — 403, proven). Then source is pushed.
2. Phone verdict on v0.3.1 (audio + touch + Level 4 play).
3. Key-art verdict (also Day 1's gate).
Submission packet: `~/workspace/game-ideas/game-off-2026/SUBMISSION.md`
(drafted Nov 13). Submit target Nov 30.
