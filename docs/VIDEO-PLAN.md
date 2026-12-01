# SHIFTWORLDS — Video Plan (Game Off 2026 devlog)

**Format (Detreck's order):** ONE long-form devlog recording the WHOLE process, then several Shorts cut from it. **Long-form FIRST, Shorts 35–60 minutes after, each Short linked to the long-form.** Nothing uploads or schedules without his tap.

**Series lane:** "I challenged AI to make a game for Game Off" — the INFINITE long-form lane (one long-form a week), applied to a jam build.

## §1 — Capture: what this box CAN and CANNOT do (read first)

**CAN (design the video around these):**
- **Headless gameplay captures** — the Godot web export runs in headless Chromium (puppeteer-core at `~/workspace/game-sprint-qa/node_modules`, Chromium at `/home/hatch/chrome/linux-157.0.8086.0/chrome-linux64/chrome`). Record milestone gameplay with the same CDP/screencast pattern used for the HTML5 QA captures: scripted playthroughs, shift moments, deaths, wins. 960×540 landscape for long-form; 1080×1920 vertical crops for Shorts.
- **Blender renders** — title/key art, Rift Gate turntable, Wren 32×32 sprite sheet showcase (Eevee, 540×960, upscale to 1080×1920).
- **Code/milestone diffs** — screen-style shots built from real files: spec excerpts, FreeBuff prompt text, git-style diffs, test battery results (Q0–Q11 green). Rendered as clean title cards / code cards in ffmpeg, not fake screenshots.
- **Figma frames** — export the UI frames as images for the video (HUD, title, win screen).

**CANNOT (do not promise these):**
- Talking-head / webcam footage of Detreck. No camera on this box.
- Live desktop screen recording. No desktop to record.
- His voice. **No TTS in the VM, no faking his voice/face (standing rule).** Narration is Detreck's step (he records VO on his phone) OR an espeak-ng placeholder track clearly labelled as placeholder in the kit — never presented as his voice.
- Music with a fake "live jam" feel — use the game's own music loops + clean SFX beds.

**Edit:** CapCut web with his live session (never log in as him). ffmpeg CapCut-style cut is the honest fallback, labelled **NOT CapCut-web** (standing rule).

## §2 — Long-form structure (target 8–12 min, 16:9 1920×1080)

| Time | Beat | Footage |
|---|---|---|
| 0:00–0:10 | **HOOK** — "GitHub gave me one word — SHIFT — and 30 days. I gave it to AI." World-flip on screen in second 1. | Headless capture: Wren shifts mid-air, bridge appears. Big bold text. |
| 0:10–0:45 | **SETUP** — the jam, the theme, the rules (public repo, Dec 1 deadline), why THIS jam (AI welcome — the other two banned it). | Title cards + jam page text (fair use: short quotes, not a read-out). |
| 0:45–2:00 | **CONCEPT PICK** — 3 ideas in 30 seconds each (gears / two worlds / shapeshift), the pick + why. Gear idea rejected on camera ("that's DROP RUSH again"). | Blender/code cards + quick gameplay sketches. |
| 2:00–4:30 | **M1 BUILD** — scaffold → player → SHIFT. Real milestones, real footage. The first working shift. | Headless captures per milestone + prompt cards. |
| 4:30–6:30 | **FAILURES (honest)** — the phase-crash bug that ate the player, the meter that drained backwards, the FreeBuff reply that said "saved" and wasn't. Fixes shown, not hidden. | Bug captures + fixed captures side by side. |
| 6:30–8:00 | **M2/M3** — Void world, crossing chasers, audio, Figma UI. The game becoming a game. | Captures + Figma frame exports. |
| 8:00–9:30 | **SUBMISSION** — itch page, repo link, the submit click, the wait. | Real itch page capture (browser stills). |
| 9:30–end | **ASK** — "What should I add next?" Community drives the post-jam polish. End card: long-form link + "Link in bio." | End card (Figma frame). |

**Retention shape:** Hook → Setup → Escalation → Twist → Payoff (HistoryCaps formula, adapted). One curiosity loop per section ("will the shift kill him?" → "the fix is dumber than you think").

## §3 — Shot / capture list (per milestone — capture AS you build, not after)

| Milestone | Captures needed |
|---|---|
| M1 scaffold | Project tree card; first boot (title screen). |
| M1 player | Walk/jump capture; first SHIFT (the money shot — mid-air world flip). |
| M1 meter | Meter draining in Underworld → forced shift-out. |
| M1 phase crash | Shift into solid ground → "PHASE CRASH!" → respawn. |
| M1 shards/gate | All 3 shards → gate → win screen. |
| M1 touch | Phone-shaped capture: touch buttons driving move/jump/shift. |
| M2 | Void world reveal; crossing chaser telegraph + cross; timed gate. |
| M3 | Juice reel: particles, shake, crossfade, Figma UI frames, Blender key art. |
| Submission | itch page + repo link + submit confirmation. |

**Capture spec:** 960×540 @ 30fps for long-form (ffmpeg from CDP screencast frames or `Page.captureScreenshot` sequences). Vertical Shorts: 1080×1920, center-crop the gameplay or re-frame the capture at 540×960. Keep every raw capture in `docs/captures/` with a date + milestone name. Never stage footage that didn't happen — every clip must be a real build running.

## §4 — Shorts (cut from the long-form, posted 35–60 min after it, each linked to it)

| # | Hook (on screen, second 1) | Moment | Length |
|---|---|---|---|
| S1 | "One button flips the world." | The mid-air shift money shot. | ~20s |
| S2 | "The dark hunts you." | Chaser spawns; Wren barely escapes. | ~20s |
| S3 | "I told AI to make a game. It lied to me." | The "saved but wasn't" FreeBuff fail + fix. | ~25s |
| S4 | "I shifted into a wall." | Phase-crash fail compilation (3 crashes, escalating). | ~20s |
| S5 | "What should I add next?" | The ask — Void world tease + comment CTA. | ~20s |
| S6 | "We submitted it." | Submission moment + itch link. | ~20s |

**Shorts rules:** 9:16 1080×1920, hook in second 1, big outlined in-video text, white-on-black bottom captions, end card "Full devlog — link in bio" + long-form link in the description. No subscribe plea. QC 90+ gate applies (same as all Shorts).

## §5 — Posting order & schedule

1. **Submit the game first** (Nov 30 target). The long-form's final beat IS the submission — it cannot post before the game exists.
2. **Long-form posts** (Dec 1, after submission — exact slot is Detreck's tap).
3. **Shorts post 35–60 minutes after the long-form**, one at a time, each with the long-form linked in its description. Stagger per his cadence (5 minutes apart across channels is the Shorts rule; these six go to Blitzstudios).
4. **Community loop:** comments on "what should I add next" get collected; the top-voted addition becomes the post-jam polish build; a follow-up Short shows it being added (the TACTICAL-ISH community-vote engine, applied to the jam game).

## §6 — What the video needs from Detreck (his steps only)

- **Narration VO** (phone recording) OR approval to ship with espeak-ng placeholder labelled as such. No voice is faked.
- **Tap on the long-form slot + the six Shorts slots.**
- **Tap on the public GitHub repo creation** (jam requirement — see GDD §9; build is not blocked on it, submission is).
- **Phone verdict on M1/M2/M3** (the game gate — the video cannot honestly show a game he hasn't played).

## §7 — Production order (for the coordinator)

1. GDD + M1 spec (done — this folder).
2. M1 build (FreeBuff P0→P3 via parent) + capture AS YOU GO (§3).
3. M2 build + captures. M3 polish + captures.
4. Long-form kit assembly (captures + cards + VO script) → edit (CapCut web w/ his session, or ffmpeg labelled NOT CapCut-web).
5. Shorts cut from the long-form → QC 90+ each → his tap on slots → post long-form → Shorts 35–60 min after, linked.
