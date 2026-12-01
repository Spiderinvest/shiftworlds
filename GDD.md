# SHIFTWORLDS — GDD v1.0

**Game Off 2026 entry — theme SHIFT**

| | |
|---|---|
| Working title | **SHIFTWORLDS** |
| Jam | GitHub Game Off 2026 — https://itch.io/jam/game-off-2026 |
| Theme | **SHIFT** |
| Jam window | Nov 1 – Dec 1, 2026 · submit by **Dec 1, 13:37 PST (16:37 EST)** |
| Entrant status | **JOINED 2026-11-11** — Southaceyt, 3,832nd entrant |
| Engine | Godot 4.7 (same proven pipeline as INFINITE) |
| Godot binary | `~/workspace/infinite-living-world/toolchain/godot` |
| Project dir | `~/workspace/game-ideas/game-off-2026/` |
| Save key | `shiftworlds.save.v1` |
| Price | FREE (jam entry — this is a jam build, NOT the premium TACTICAL-ISH game) |
| Build method | FreeBuff web (prompts as text) + coding agents + Blender + Figma UI |

## §1 — The three SHIFT concepts (one page each)

### Concept A — GEARSHIFT ("shift gears")
**Hook:** Every gear you shift changes a law of physics.
**Verb:** Drive + shift gears. 1st gear = normal. 2nd = gravity flips (you drive on the ceiling). 3rd = time slows. 4th = brakes vanish, boost kicks in.
**Win:** Finish the route before the clock runs out; each delivery pays out.
**How SHIFT reads:** The most literal reading in the book — and Game Off's own jam page suggests exactly this game ("a racing game where shifting gears changes more than your speed"). That is the problem: it is the page's example, not our idea.
**Why it's fun in 60 seconds:** Flipping gravity mid-corner is immediately funny and readable.
**Why it loses:** Too close to DROP RUSH (delivery driver, built Nov 10) — same fantasy, different mechanic. A jam entry that reads as "DROP RUSH again" fails the originality test, and the fun is a one-trick gimmick: once you've flipped gravity twice, the joke is spent and the game is just a racer.

### Concept B — SHIFTWORLDS (PICKED)
**Hook:** One button flips the world. The floor you're standing on doesn't exist in the other one.
**Verb:** SHIFT. Move + jump to navigate; SHIFT swaps between two overlapping realities — the bright Overworld and the shadow Underworld. Platforms, shards, and enemies exist in only one world at a time. The floor under your feet in one world is a pit in the other.
**Win:** Reach the Rift Gate at the end of each level. Collect shards in BOTH worlds on the way.
**How SHIFT reads:** The verb IS the theme word. Every decision in the game is a shift: shift to cross a gap, shift to dodge a chaser, shift to grab a shard that only exists in the dark.
**Why it's fun in 60 seconds:** 0:00–0:10 you walk and jump. 0:10 you press SHIFT and the whole world inverts under you — the pit becomes a bridge. 0:15 first shard (it only exists in the Underworld). 0:45 the first shadow chaser notices you and you learn the real rule: the Underworld is useful AND it hunts you.
**Why it wins:** Cleanest Tiny Heist formula fit (one verb, visible risk, escalation ladder, replay layers — §3). Deepest escalation of the three: new world (Void) in level 3, moving platforms that differ per world, timed gates, chasers that cross worlds. Most buildable in 20 days: a 2D Godot platformer with 32×32 sprites is the most verifiable thing on this box. The shift itself is the shareable moment — a clip of a player shifting mid-air to land on a bridge that didn't exist a frame ago is the "I HAVE TO SHOW SOMEONE THIS" beat.

### Concept C — SHIFT SKIN (shapeshift runner)
**Hook:** You are a bird, a mole, and a boulder — sometimes all three in one second.
**Verb:** SHIFT form (one tap cycles bird → mole → boulder → fish). Bird flies gaps, mole digs under walls, boulder smashes barriers, fish swims.
**Win:** Survive the track; wrong form at a hazard = crash.
**How SHIFT reads:** Shapeshifting is a strong SHIFT reading, and the fails are hilarious (a bird turning into a boulder mid-air).
**Why it's fun in 60 seconds:** The first three form-changes land as jokes and the pace is instant.
**Why it loses:** The shift is a menu choice, not a spatial decision — the game becomes memorization of the track order, and memorization is not a decision. The runner format is a score-chaser, and the premium track deliberately avoids hyper-casual score chasers. Escalation is just "faster + more hazards," which is the weakest ladder of the three. Funny for a Short, thin for a game.

**Decision:** Build **Concept B — SHIFTWORLDS**. A is the jam page's example and DROP RUSH's cousin. C is a great Short and a thin game. B is the game.

## §2 — The game

**Player fantasy:** You are Wren, the Shift Kid, carrying the last Shift Lantern. The worlds split; only you can cross. The lantern is the reason the shift exists and the thing the chasers want.

**Core loop:** Enter level → read both worlds (ghosted preview) → move/jump → SHIFT at the right moment → grab shards → dodge chasers → reach the Rift Gate → new decision (which level, which mission, which rank to chase).

**First 60 seconds (Level 1, "Two Floors"):**
- 0:00–0:05 — Title → one tap PLAY → straight into live play. Wren stands on a bright platform. "MOVE — ARROWS. JUMP — Z. SHIFT — SPACE."
- 0:05–0:15 — Walk, jump a small gap. First shard visible ahead — in the Underworld only (ghosted purple outline).
- 0:10–0:20 — Press SHIFT. World inverts: warm sky goes violet, the pit becomes a bridge, the shard is solid. Grab it. Shift meter ticks down.
- 0:20–0:45 — Two more shifts across a gap that only exists in one world. Meter management is the lesson: Underworld drains, Overworld refills.
- 0:45–0:60 — First shadow chaser spawns in the Underworld. It drifts toward you. You learn the real rule: the dark is useful AND it hunts you. Rift Gate opens. Level complete.

**The two worlds:**
- **Overworld** — warm, bright: sky blue, grass green, sun gold. Shift meter refills here. Safe, but full of pits.
- **Underworld** — shadow violet/magenta, same layout, different solidity: bridges where the Overworld has pits, walls where the Overworld is open. Shift meter drains here (~8s of continuous dark). Shadow chasers live here.
- **The Void (Level 3+)** — third world on the same SHIFT cycle (Over → Under → Void → Over). Void is black-and-gold, has no gravity on some platforms (float), and drains the meter twice as fast. Unlocking it is the mid-game escalation.

**Hazards & enemies:**
- Pits (Overworld) / phase walls (Underworld) — shifting into solid ground = **phase crash** (death, instant restart at checkpoint).
- Shadow chasers — drift toward Wren while he is in the Underworld; despawn if he shifts out. Level 2+: chasers that CROSS worlds on a timer (telegraphed 1s before crossing).
- Spike pits, timed gates (open in one world only, 3s window), moving platforms whose paths differ per world.

**Levels (M1: Level 1 only. M2: Levels 2–3. M3: polish + Level 4 if verified):**
1. Two Floors — teach move/jump/shift/meter. 3 shards.
2. Crossed Paths — moving platforms differ per world; first crossing chaser. 5 shards.
3. The Void Opens — third world, float platforms, timed gates. 7 shards.
4. (M3 only, if M2 verifies) The Rift Gate — everything combined, no checkpoints.

**Controls:**
- Desktop: Arrows/WASD move, Z / Up / W jump, SPACE shift, P pause, M mute.
- Touch: left/right buttons, JUMP button, big SHIFT button (thumb-sized, gold). `touch-action:none` (the proven fix — touch sticks without it).
- One-tap PLAY drops straight into live play. No menu maze.

## §3 — Tiny Heist formula compliance (10 points)

1. **5-second fantasy** — not a menu: title → PLAY → you are Wren, lantern lit, world split in front of you.
2. **One-tap play** — PLAY is the biggest button on the title screen; no account, no loading screen.
3. **Tutorial = 3 success-gated steps** — (1) move to the marker, (2) jump the gap, (3) SHIFT to grab the ghosted shard. Arrow + glow + big verb; keyboard AND touch; each step only advances on success.
4. **One verb + visible risk** — SHIFT is the verb. Risk is visible twice: the shift meter (drains in the dark) and the chaser proximity (they glow when close).
5. **Graphics + audio are juice** — distinct SFX per action (shift whoosh, shard chime, chaser hiss, gate fanfare), music switches per world (bright → shadow), first-tap audio unlock, persisted mute.
6. **Escalation = new behaviours, not reskins** — Void world, crossing chasers, timed gates, differing moving platforms. Not "same level, darker."
7. **Spend changes play** — no shop in the jam build (free entry). The equivalent: shards are the spend — collecting a world's shards unlocks that world's "Lantern Ranks" (cosmetic lantern colors + trail effects). Collecting changes what you look like and what you chase. (Cut list: no currency shop — jam scope.)
8. **4 visible replay layers** — (1) shards per level (both worlds), (2) par times, (3) deathless runs, (4) mastery ranks (Bronze → Silver → Gold per level).
9. **Save trust** — best times, shards, ranks, mute persist. Corrupt save can't brick boot (sanitizer: validate + coerce every field, drop bad keys, persist the repair).
10. **Jam shape** — guarded nothing (no ads in a jam build), instant restart, no energy/P2W/loot boxes/forced ads. Free on itch, source in a public GitHub repo.

## §4 — Progression & retention

- **3 active missions** (rotating, Tiny Heist style): e.g. "Grab 5 Underworld shards," "Finish Level 2 with no phase crash," "Beat Level 1 par time."
- **Lantern Ranks** per level: Bronze (finish) → Silver (finish + all shards) → Gold (finish + all shards + under par).
- **Personal bests** on every level (time, deaths, shards).
- **Post-jam hook (the video's ask):** "what should I add next" — community votes drive the post-jam polish (Level 4, new worlds, new chaser types).

## §5 — Art direction

- **32×32 pixel sprites are the normal size** (Detreck's standing rule, all games). Wren, chasers, shards, tiles — all 32×32, one sprite system across the whole game.
- **Chunky, bright, playful — never bland:** thick outlines, saturated per-element colors, pill buttons with depth. Overworld = sky blue + grass green + sun gold. Underworld = violet + magenta + shadow purple. Void = black + gold.
- **Blender** for title/key art + the Rift Gate 3D render (original geometry, mesh/topology pass before use). 2D sprites are code-drawn/pixel art at 32×32 — Blender does not generate sprites.
- **Figma for the UI** (Detreck's standing direction — UI designed in Figma, not hand-coded). HUD (meter, shards, timer), title, pause, level-complete, death screens. Figma file is the UI source of truth; implementation follows the frames.
- **Readability first:** the two worlds must read at a glance — a player mid-jump must know which world they are in from color alone.

## §6 — Audio

- Music: two loops (Overworld bright, Underworld shadow) that crossfade on SHIFT. Title loop.
- SFX: shift whoosh, jump, land, shard chime, chaser hiss, phase-crash thud, gate fanfare, UI clicks.
- First-tap audio unlock; persisted mute (M). No TTS in the build. (Video narration is a separate matter — see VIDEO-PLAN.md.)

## §7 — Technical

- **Godot 4.7**, GDScript only. Web export (HTML5) for itch. Desktop + mobile landscape + touch.
- **Save:** `shiftworlds.save.v1` (Godot `user://` save file) + boot-time sanitizer (validate/coerce every field).
- **Performance targets:** <3s load, stable 60fps on desktop / 30fps+ on phone, small export, 0% crash target, instant restart (<1s).
- **QA gates (every milestone):** headless self-test battery (movement, shift, meter, chaser, win/lose, save, touch buttons dispatch real input) + zero console errors + phone verdict from Detreck (headless green is not done).
- **Debug handle:** `window.__SW` on the web export (same pattern as `__DR`/`__LC`).

## §8 — Scope & cut list

- **M1 (Nov 11–15):** One mechanic (SHIFT between 2 worlds) + Level 1. Move, jump, shift, meter, 3 shards, Rift Gate, win/lose, instant restart, touch controls, save. Verified headless + phone link.
- **M2 (Nov 16–22):** Levels 2–3, Void world, crossing chasers, timed gates, moving platforms, missions, ranks, audio (music + SFX), Figma UI implemented.
- **M3 (Nov 23–27):** Polish + juice (particles, screen shake on phase crash, world-crossfade), Blender key art, Level 4 only if M2 verifies clean, full QA battery, phone verdict.
- **Submission (Nov 28–30):** itch page + public GitHub repo link + final verify + submit Nov 30 (buffer before Dec 1, 13:37 PST).
- **CUT (not in the jam build):** currency shop, Level 5+, multiplayer, daily objectives, leaderboards, paid anything. Post-jam only, community-voted.

## §9 — Jam rules compliance checklist

- [ ] Game built during November 2026 (M1 starts Nov 11 — inside the window).
- [ ] Theme SHIFT interpreted (the verb IS the theme word).
- [ ] Any engine allowed — Godot 4.7. ✓
- [ ] Source code in a PUBLIC GitHub repo — **Detreck creates the repo himself** (connected GitHub App cannot create repos — 403, proven). Flagged as his one step before submission; build is NOT blocked on it.
- [ ] Game submitted on itch.io (Southaceyt) with the repo link, by Dec 1, 13:37 PST.
- [ ] Free to enter; entry is free on itch. ✓
- [ ] AI coding agents explicitly welcome ("your AI coding agent can help you ship"). ✓ — this is why Game Off won over Godot Wild Jam (total AI ban) and Metroidvania Month (generative-AI audiovisual ban + free-only).
- [ ] Voting categories: Overall, Gameplay, Graphics, Audio, Innovation, Theme Interpretation. Voting ends Jan 1, 2027.
- [ ] No third-party assets without attribution. All art/code original (Blender original geometry, code-drawn sprites, Figma UI).
- [ ] No predatory mechanics (no ads, energy, P2W, loot boxes) — jam build is clean by design.

## §10 — Timeline (Nov 11 – Dec 1)

| Dates | Work |
|---|---|
| Nov 11–12 | GDD + M1 spec + FreeBuff P0/P1 (scaffold, player, shift) |
| Nov 13–15 | M1 build + verify (headless battery + phone link) |
| Nov 16–19 | M2 build (Levels 2–3, Void, chasers, gates) |
| Nov 20–22 | M2 verify + audio + Figma UI implementation |
| Nov 23–25 | M3 polish + juice + Blender key art |
| Nov 26–27 | Full QA battery + phone verdict (Detreck) |
| Nov 28–30 | itch page + repo link + final verify + **SUBMIT Nov 30** |
| Dec 1 | Buffer (deadline 13:37 PST / 16:37 EST) |

School + basketball protected — this plan assumes short evening sessions and autonomous build/verify work in between.

## §11 — Risks (honest)

- **FreeBuff web runs can fail silently** (the INFINITE M2 prompt-2 lesson: reply said "saved" but files were never written). Mitigation: verify every "saved" claim by grep/mtime before reporting; never trust a reply.
- **Godot web export on a phone** is the riskiest verification step; the phone verdict is the gate for a reason.
- **Scope creep** is the jam-killer. The cut list (§8) is a wall, not a suggestion — anything not in M1/M2/M3 waits for the community vote.
- **The GitHub repo step belongs to Detreck** (he creates it). If it slips, submission slips — flag it early, not on Nov 30.
