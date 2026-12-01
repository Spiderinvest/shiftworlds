class_name BackgroundFX
extends Node2D

## Per-world gradient sky behind the tiles: vertical gradient + horizon
## glow + deterministic stars/motes, crossfaded with the world shift.
## Pure visuals — no gameplay, no collision, no scene-file changes:
## WorldManager creates one at runtime, right after the Background
## ColorRect (which stays exactly as the tests assert it: z -3, 960x540,
## overworld blue). This node draws at z -2: above the ColorRect, below
## every tile layer (Underworld -1, Overworld 0, Void -2 but later in
## tree order, so it still draws over this node).
## v0.6.4 — the flat ColorRect was the plainest remaining element.

const VIEW_W: float = 960.0
const VIEW_H: float = 540.0
const BANDS: int = 24
const GLOW_BANDS: int = 5
const GLOW_TOP_Y: float = 380.0
const CROSSFADE_TIME: float = 0.25

## Per-world palette: gradient top/bottom, horizon glow, mote colour.
const PALETTES: Dictionary = {
	"overworld": {
		"top": Color(0.16, 0.48, 0.82), "bottom": Color(0.55, 0.82, 0.97),
		"glow": Color(1.00, 0.85, 0.45), "mote": Color(1.00, 0.95, 0.75),
		"motes": 36, "stars": 0,
	},
	"underworld": {
		"top": Color(0.08, 0.04, 0.18), "bottom": Color(0.20, 0.09, 0.40),
		"glow": Color(0.55, 0.35, 0.90), "mote": Color(0.75, 0.60, 1.00),
		"motes": 48, "stars": 12,
	},
	"void": {
		"top": Color(0.02, 0.02, 0.04), "bottom": Color(0.07, 0.04, 0.11),
		"glow": Color(1.00, 0.78, 0.30), "mote": Color(1.00, 1.00, 1.00),
		"motes": 16, "stars": 90,
	},
}

var _from_pal: Dictionary = {}
var _to_pal: Dictionary = {}
var _blend: float = 1.0
var _tween: Tween = null
var _time: float = 0.0


func _ready() -> void:
	z_index = -2
	var manager: Node = null
	if get_parent() != null:
		manager = get_parent().get_node_or_null("WorldManager")
	if manager != null and manager.has_signal("world_changed"):
		manager.world_changed.connect(_on_world_changed)
		_from_pal = PALETTES.get(str(manager.get("current_world")), PALETTES["overworld"])
	else:
		_from_pal = PALETTES["overworld"]
	_to_pal = _from_pal.duplicate()
	_blend = 1.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_world_changed(world_name: String) -> void:
	_from_pal = _displayed_palette()
	_to_pal = PALETTES.get(world_name, PALETTES["overworld"])
	_blend = 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_blend", 1.0, CROSSFADE_TIME)


func _displayed_palette() -> Dictionary:
	var out: Dictionary = {}
	for key in _to_pal.keys():
		var a: Variant = _from_pal.get(key)
		var b: Variant = _to_pal.get(key)
		if a is Color and b is Color:
			out[key] = (a as Color).lerp(b as Color, _blend)
		else:
			out[key] = b
	return out


func _draw() -> void:
	var pal: Dictionary = _displayed_palette()
	var top: Color = pal["top"]
	var bottom: Color = pal["bottom"]
	var glow: Color = pal["glow"]
	var mote_col: Color = pal["mote"]
	var mote_count: int = int(pal["motes"])
	var star_count: int = int(pal["stars"])

	# Vertical gradient, 24 opaque bands.
	var band_h: float = VIEW_H / float(BANDS)
	for i in BANDS:
		var t: float = float(i) / float(BANDS - 1)
		draw_rect(Rect2(0.0, float(i) * band_h, VIEW_W, band_h + 1.0), top.lerp(bottom, t))

	# Horizon glow: translucent bands fading upward from the bottom.
	var glow_h: float = (VIEW_H - GLOW_TOP_Y) / float(GLOW_BANDS)
	for i in GLOW_BANDS:
		var a: float = 0.10 * (1.0 - float(i) / float(GLOW_BANDS))
		var c: Color = glow
		c.a = a
		draw_rect(Rect2(0.0, GLOW_TOP_Y + float(i) * glow_h, VIEW_W, glow_h + 1.0), c)

	# Deterministic stars (Void mostly): fixed positions, gentle twinkle.
	for i in star_count:
		var sx: float = _hash01(i, 11) * VIEW_W
		var sy: float = _hash01(i, 23) * (VIEW_H * 0.62)
		var tw: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * (1.0 + _hash01(i, 37) * 2.0) + _hash01(i, 53) * 6.28))
		var sc: Color = mote_col
		sc.a = tw
		var r: float = 1.0 + _hash01(i, 71) * 1.2
		draw_circle(Vector2(sx, sy), r, sc)

	# Deterministic motes: slow horizontal sway, soft alpha.
	for i in mote_count:
		var mx: float = _hash01(i, 101) * VIEW_W
		var my: float = _hash01(i, 103) * VIEW_H
		var sway: float = sin(_time * (0.25 + _hash01(i, 107) * 0.4) + _hash01(i, 109) * 6.28) * 7.0
		var ma: float = 0.25 + 0.35 * (0.5 + 0.5 * sin(_time * (0.6 + _hash01(i, 113) * 0.8) + _hash01(i, 127) * 6.28))
		var mc: Color = mote_col
		mc.a = ma
		var s: float = 2.0 + _hash01(i, 131) * 2.0
		draw_rect(Rect2(mx + sway, my, s, s), mc)


## Deterministic 0..1 hash from integer inputs — same sky every run,
## so replays and screenshots stay stable. No RNG state.
func _hash01(n: int, salt: int) -> float:
	var h: int = (n * 374761393 + salt * 668265263) & 0x7fffffff
	return float(h % 10000) / 10000.0
