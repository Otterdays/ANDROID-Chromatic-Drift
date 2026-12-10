extends Node2D
class_name FxLayer

## Lightweight juice layer: burst particles, shockwave rings, floating
## score popups, and ambient menu sparkles. All code-drawn, zero assets.
## Hard caps keep draw calls tiny on mobile.

const MAX_PARTICLES: int = 180
const MAX_RINGS: int = 16
const MAX_POPUPS: int = 14

var _particles: Array = []
var _rings: Array = []
var _popups: Array = []
var _ambient_timer: float = 0.0
var _time: float = 0.0
var _font: Font = null


func burst(pos: Vector2, color: Color, count: int = 14, speed: float = 380.0,
		life: float = 0.5, size: float = 5.0) -> void:
	for i in range(count):
		if _particles.size() >= MAX_PARTICLES:
			return
		var ang: float = randf() * TAU
		var spd: float = speed * randf_range(0.25, 1.0)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": life * randf_range(0.6, 1.15),
			"max_life": life,
			"color": color,
			"size": size * randf_range(0.6, 1.4),
		})


func ring(pos: Vector2, color: Color, max_radius: float = 150.0,
		life: float = 0.45, width: float = 5.0) -> void:
	if _rings.size() >= MAX_RINGS:
		_rings.remove_at(0)
	_rings.append({
		"pos": pos,
		"radius": 18.0,
		"max_radius": max_radius,
		"life": life,
		"max_life": life,
		"color": color,
		"width": width,
	})


func popup(pos: Vector2, text: String, color: Color) -> void:
	if _popups.size() >= MAX_POPUPS:
		_popups.remove_at(0)
	_popups.append({
		"pos": pos + Vector2(randf_range(-32.0, 32.0), -20.0 - float(_popups.size() % 4) * 46.0),
		"text": text,
		"color": color,
		"life": 0.95,
		"max_life": 0.95,
	})


func clear_all() -> void:
	_particles.clear()
	_rings.clear()
	_popups.clear()


func _ready() -> void:
	_font = ThemeDB.fallback_font


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if Global.is_paused:
		return
	_time += delta

	# Ambient rising sparkles behind the menu / game-over panels.
	if not Global.is_playing:
		_ambient_timer -= delta
		if _ambient_timer <= 0.0 and _particles.size() < MAX_PARTICLES:
			_ambient_timer = 0.13
			var col: Color = Global.get_channel_color(randi() % 3)
			col.a = 0.7
			_particles.append({
				"pos": Vector2(randf_range(40.0, 1040.0), 1960.0),
				"vel": Vector2(randf_range(-28.0, 28.0), randf_range(-190.0, -110.0)),
				"life": randf_range(2.2, 3.6),
				"max_life": 3.6,
				"color": col,
				"size": randf_range(2.0, 4.5),
			})

	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		var life_left: float = float(p["life"]) - delta
		if life_left <= 0.0:
			_particles.remove_at(i)
			continue
		p["life"] = life_left
		var vel: Vector2 = p["vel"]
		vel = vel.lerp(Vector2.ZERO, delta * 1.6)
		vel.y += 260.0 * delta
		p["vel"] = vel
		p["pos"] = (p["pos"] as Vector2) + vel * delta

	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		var r_life: float = float(r["life"]) - delta
		if r_life <= 0.0:
			_rings.remove_at(i)
			continue
		r["life"] = r_life
		var t: float = 1.0 - r_life / float(r["max_life"])
		r["radius"] = lerpf(18.0, float(r["max_radius"]), 1.0 - pow(1.0 - t, 2.0))

	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		var p_life: float = float(p["life"]) - delta
		if p_life <= 0.0:
			_popups.remove_at(i)
			continue
		p["life"] = p_life
		p["pos"] = (p["pos"] as Vector2) + Vector2(0.0, -135.0) * delta

	queue_redraw()


func _draw() -> void:
	var font: Font = _font

	for p in _particles:
		var d: Dictionary = p
		var frac: float = clampf(float(d["life"]) / float(d["max_life"]), 0.0, 1.0)
		var col: Color = d["color"]
		col.a *= frac
		var pos: Vector2 = d["pos"]
		var vel: Vector2 = d["vel"]
		draw_line(pos - vel * 0.035, pos, col, float(d["size"]) * 0.7)
		draw_circle(pos, float(d["size"]) * (0.4 + 0.6 * frac), col)

	for r in _rings:
		var d: Dictionary = r
		var frac: float = clampf(float(d["life"]) / float(d["max_life"]), 0.0, 1.0)
		var col: Color = d["color"]
		col.a *= frac
		draw_arc(d["pos"], float(d["radius"]), 0.0, TAU, 48, col, float(d["width"]) * frac + 1.0)

	for p in _popups:
		var d: Dictionary = p
		var frac: float = clampf(float(d["life"]) / float(d["max_life"]), 0.0, 1.0)
		var pop: float = 1.0 + 0.22 * clampf((frac - 0.88) * 8.0, 0.0, 1.0)
		var font_size: int = int(34.0 * pop)
		var text: String = String(d["text"])
		var pos: Vector2 = d["pos"]
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		var col: Color = d["color"]
		col = col.lerp(Color.WHITE, 0.15)
		col.a = minf(frac * 2.0, 1.0)
		var shadow := Color(0.0, 0.0, 0.05, col.a * 0.85)
		draw_string(font, Vector2(pos.x - tw * 0.5 + 4.0, pos.y + 4.0), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, shadow)
		draw_string(font, Vector2(pos.x - tw * 0.5, pos.y), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, col)
