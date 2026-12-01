# SHIFTWORLDS — Key Art Notes

Renders for the itch page + devlog. Built 2026-11-11 (M1/M2 window).

## Deliverables (all in this folder)

| File | Size | What it is |
|---|---|---|
| `key-art-1920x1080.png` | ~2.1 MB | itch cover: Wren mid-shift, lantern lit, split world (violet UW left / sky OW right), Rift Gate background left (2.5-turn spiral portal), black+gold Void moon top-right, big gold 3D `SHIFTWORLDS` title |
| `key-art-640x360.png` | ~0.3 MB | Same frame downscaled — thumbnail legibility check (title + Wren + split all read at 640px) |
| `rift-gate.png` | ~2.0 MB | Rift Gate standalone: gold ring, violet disc, gold 2.5-turn spiral swirl + bright heart, 3 orbiting shards, violet field |
| `wren-hero.png` | ~1.1 MB | Wren hero still, 1080x1080, lit lantern in hand (glowing core + gold cage), facing camera, Overworld (sky + grass) |

## Source

- `build_key_art.py` — the build script (deterministic; re-runs from scratch).
- `key_art.blend` — working scene saved by the script (M3 can iterate from it).
- Wren is the **existing rigged Hero** from `~/workspace/roblox-anim-blender/character.blend`
  (gold NEXX-style helmet, black dreads, white hoodie + blue/gold band, jeans,
  black boots with gold guards, classic oval-eyes + shallow-smile face).
  The rig is REUSED, not rebuilt. All set geometry is original Blender
  primitives (planes, cubes, torus, icosahedron gems, text). No external
  assets, no Roblox assets/decals/textures anywhere.

## Render settings

- Blender 4.0.2, **Eevee** (`BLENDER_EEVEE_NEXT`), 32 TAA samples, bloom on
  (threshold 0.7), no soft shadows, no volumetrics.
- Cameras: CamKey (0, 17, 3.7) → (0, 0, 3.4), 40 mm · CamGate (5.5, 7.0, 3.8) →
  (5.5, −6.0, 3.8), 40 mm · CamHero (0, 8.5, 3.3) → (0, 0, 2.9), 40 mm.
- Poses are manual pose-bone rotations (no action): key art = mid-shift jump
  (right arm raised holding the lantern, legs split); hero = standing, lantern
  held forward. Lantern is parented to the `Shoulder.R` bone.
- Colours use the rig's `srgb8()` converter (sRGB → linear) before Principled
  Base Color. Palette: sky #4FB0E8, grass #3FB54A, gold #D99A36, violet #6B3FC8,
  magenta #C83FB8, Void black #0A0810.
- Mesh check in the script: 31 new meshes, 0 non-manifold (non-boundary) edges,
  0 loose verts. Boundary edges on open single-face planes/discs are expected
  and excluded from the count.

## Fix round (2026-11-11, same day — two defects the first pass shipped)

1. **Gate swirl read as a capital "C".** Root cause: the old `GateSwirl`
   torus was rotated 35° about Z after the 90° X rotation, which tilted
   its plane — half the ring sank behind the disc plane and the disc
   occluded it, leaving only a C-shaped arc visible. Replaced with a
   `spiral_tube()` helper: a 2.5-turn spiral (outer r 1.05 → inner r 0.12,
   tube 0.11) built in-plane at constant Y just in front of the disc, as
   a beveled curve converted to mesh, plus a bright `GateHeart` sphere
   (r 0.20, emission 3.0) at the centre. Swirl emission raised 0.6 → 1.5.
   Eyeballed in both shots: reads as a glowing portal, not typography.
2. **Lantern read as a tan box.** Root cause: the key pose flips the
   lantern ~109° with the arm, so one plate face ends up toward the
   camera — with wide (0.70) plates the dim core hid behind it. Fixes:
   core r 0.30 → 0.34, emission 2.5 → 5.0; both plates shrunk to small
   0.56 caps (first only the top was shrunk — the bottom plate was the
   face toward the camera, so it had to shrink too) and set wider apart
   (±0.40); bars thinned 0.08 → 0.06, moved to ±0.34, cage emission
   0.8 → 1.5; point light 60 → 150, cutoff 10 → 14. Eyeballed via
   zoomed crops of both shots: gold cap + glowing white core bulging
   past the plates + thin cage bars — reads as a LIT lantern at a
   glance, in the key art and (better still) in the hero still.

## How to re-render

```bash
cd ~/workspace/game-ideas/game-off-2026
xvfb-run -a blender -b --python art/build_key_art.py -- \
  --blend ~/workspace/roblox-anim-blender/character.blend \
  --outdir art/ --engine eevee
# --test renders only the 960x540 key-art test frame
# --engine workbench is the fallback if Eevee ever fails
```

## Environment gotchas (recorded so M3 doesn't rediscover them)

- **Plain `blender -b` cannot render on this box**: Blender 4.0 needs
  `libEGL.so.1` at startup, and headless EGL context creation fails without
  an X display. Fixed by installing `libegl1 libgl1-mesa-dri libgl1` via apt
  (the mesa `libegl-mesa0` .deb fetch failed once on a mirror connection
  error — retry with `--fix-missing`; the loader landed and rendering works)
  and running under **`xvfb-run -a`** (llvmpipe software GL). Full run
  (4 renders) takes ~2 min.
- **Text orientation**: a plain −90° X rotation leaves Blender text upside-down
  (reads as a 180° rotation on screen). The script uses
  `to_track_quat("Z", "Y")` toward the camera position instead — upright,
  not mirrored.
- **Screen-left is world +X** (camera looks down −Y): the gate sits at world
  +X to read screen-left; the Void moon at world −X reads screen-right.
- **No Freestyle** (segfaults headless). No inverted-hull outlines used —
  the chunky look comes from the black offset copy behind the gold title,
  saturated colours, and thick letterforms.

## Known nits (not failures)

- In the key art, one boot shows faint horizontal shadow banding at full res
  (Eevee shadow acne on the bent-back leg); it sits behind the title area
  and is not visible at thumbnail size.
- The gate shot has a thin sky-blue strip at the far right edge (the
  backdrop seam) — it reinforces the split-world idea; leave it.
- Skin tone: light brown, in the #8D5524–#A67C52 band (rig's verified value).
- Title lettering is Blender's default Bfont with extrude + bevel — chunky
  block letters, no custom font. A custom display font would be an M3
  polish item, not a blocker.
