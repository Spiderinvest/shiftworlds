# SHIFTWORLDS — Game Off 2026 submission packet (prepared 2026-11-12, refreshed 2026-11-18)

**Status (2026-11-22 08:42 EST, re-verified on disk by the FreeBuff lane):** v0.6.4 complete — background gradient layer (per-world sky gradient + horizon glow + deterministic stars/motes, crossfaded with the shift; visuals only). Regression on disk `hidden_files/m4_v064_regression.log`: 1777/1779 — the only 2 FAILs are the known Q11 restart wall-clock flakes (1056ms / 1257ms vs <1s), same load-scaling flake class v0.6.3 shipped on; no logic or UI assertion failed. Web export verified on disk — `export/shiftworlds-web.zip` 11,194,228 B, sha256 `01917cd17a223d4a82fe8d0e4cd3a201d1aa2af38693228d0646faa59ec7e1f9` (10 files, unzip -t clean; pck 1,081,948 B, sha256 `684ab0ef52bb2db4d42b3187c1fe2bb8bdfa173be2582ba36280ca2fd3117972`, contains BackgroundFX) — matches the live itch DRAFT build (project 5340389, uploaded 2026-11-21 09:48 EST, secret link confirmed serving v0.6.4). Key-art verdict RECEIVED 2026-11-17: title art v2 is the itch cover (verified on the secret page 2026-11-17). This packet prepares everything that does not need Detreck, so the Nov 28–30 submission window is execution only. NOTE: CHANGELOG.md's v0.6.4 entry claims "1779/1779, 0 FAIL lines" — the on-disk log shows 2 FAIL lines; the packet uses the on-disk figure (1777/1779).

**Deadline:** submit target **Nov 30, 2026**; hard deadline **Dec 1, 13:37 PST = 16:37 EST** (GDD §9–§10). Voting ends Jan 1, 2027.

## What only Detreck can do (flag early, per GDD §164)

1. **Create the empty PUBLIC GitHub repo himself** and give Muse the URL — the connected GitHub App cannot create repos (403, proven). Build is NOT blocked on this, but submission is. Do not invent a repo URL.
2. **Phone verdict** on the v0.6.4 phone link (audio + touch + Level 4 feel + new background gradients). Headless green is not done (GDD §7). If he flags fixes, they go in before final verify. Still pending as of 2026-11-22 08:42 EST — no verdict in the Nov 21/22 logs.

## Resolved since the packet was first written

- **Key-art verdict — RECEIVED 2026-11-17 (his tap):** title art v2 is the itch cover. Draft updated 2026-11-17 with title art v2 as cover + CTR copy, verified on the secret page. No longer a gate.
- **Build advanced M3 v0.3.0 → v0.6.4** (UI build v0.3.1 + export fixes + texture pass v0.6.3 + background gradients v0.6.4): pause panel (RESUME/RESTART/TITLE/MUTE), 0.4s death flash with reason text ("FELL!"), title art v2 wired as the in-game backdrop, per-world gradient skies. Regression 1777/1779 on disk (2 known Q11 wall-clock flakes only). Itch DRAFT updated 2026-11-21 09:48 EST (v0.6.4 zip is the sole upload, still Draft, free, unpublished; supersedes the v0.6.3 upload of 2026-11-17).

## itch.io page copy (draft — paste when publishing; game is free)

**Title:** SHIFTWORLDS
**Tagline:** One button flips the world. Overworld or Underworld — your call.
**Description (draft):**
SHIFTWORLDS is a one-button world-flip platformer. Play Wren, the Shift Kid, and carry the last Shift Lantern. One button flips between the Overworld and the Underworld — platforms, hazards and paths exist in one world and not the other, so every jump is a decision. Four levels, shard hunts, crossing chasers, timed gates, moving platforms, ranks, and a save that remembers your progress. Built in Godot 4 for GitHub Game Off 2026 under the SHIFT theme. Free in your browser — keyboard, mouse, or touch.

**Controls (draft):** Arrow keys / A-D move · Space / W / ↑ jump (hold for higher) · Shift / tap the SHIFT button to flip worlds · P pause. Touch: on-screen buttons.

**Categories/tags (draft):** Platformer, Puzzle-Platformer, Godot, Game Jam, Game Off 2026. Genre: Platformer. Free.

**Repo link field:** [Detreck's public GitHub repo URL — not yet created; leave blank until he supplies it. Never invent it.]

## Final-verify checklist (run Nov 28–30, in order)

- [ ] Phone verdict received (or explicitly waived by Detreck) — record date + notes
- [x] Key art verdict received and wired (2026-11-17: title art v2 as cover, verified on secret page)
- [ ] Full regression re-run green on the exact build being submitted (1777/1779 baseline 2026-11-21, 2 known Q11 wall-clock flakes; re-run, don't trust the old number)
- [ ] Web export rebuilt from final code; Chromium play check: boot 0 errors, L1–L4 load, 3-world SHIFT cycle, save persists
- [ ] itch upload: web export zip on project 5340389 (SHIFTWORLDS draft), play-in-browser ON, version stamped v0.6.4+ in HTML
- [ ] Public GitHub repo URL from Detreck pasted in the itch description / submission form
- [ ] Jam rules re-checked (GDD §9): built Nov 2026 ✓, SHIFT theme ✓, Godot ✓, public repo (Detreck's step), free entry ✓, no predatory mechanics ✓, original assets with attribution note if any third-party asset crept in
- [ ] Submit on itch.io Game Off page by Nov 30 (buffer before Dec 1, 13:37 PST)
- [ ] Stop the `shiftworlds-work-loop` 15-min cron and report once (freebuff-queue item 4 close-out)
- [ ] Long-form devlog posts only AFTER submission (VIDEO-PLAN rule: the final beat IS the submission)

## Open risks carried forward

- Phone verdict on v0.6.4 still pending — M2's never arrived either. If fixes surface now, they go in FIRST (per spec caveat).
- Q14 float-dwell flake noted 2026-11-11 (watch only, not a blocker).
- FreeBuff "saved" claims must be grep/mtime-verified (GDD §11) — never trust a reply.
