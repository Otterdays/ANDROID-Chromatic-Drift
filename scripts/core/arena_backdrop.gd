extends Node2D
class_name ArenaBackdrop

## Layered procedural backdrop: gradient void, aurora bands, twinkling
## starfield, scrolling neon grid, lane guides, horizon glow, fever speed
## lines, and a low-HP danger pulse. All code-drawn, deterministic seeds.

const WIDTH: float = 1080.0
const HEIGHT: float = 1920.0
const GRID_STEP: float = 120.0
const STAR_COUNT: int = 72
const STREAK_COUNT: int = 14

var _scroll_y: float = 0.0
var _shake_strength: float = 0.0
var _time: float = 0.0
var _star_x: PackedFloat32Array = PackedFloat32Array()
var _star_y: PackedFloat32Array = PackedFloat32Array()
var _star_s: PackedFloat32Array = PackedFloat32Array()
var _streak_x: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	for i in range(STAR_COUNT):
		_star_x.append(rng.randf_range(0.0, WIDTH))
		_star_y.append(rng.randf_range(0.0, HEIGHT))
		_star_s.append(rng.randf_range(1.6, 3.6))
	for i in range(STREAK_COUNT):
		_streak_x.append(rng.randf_range(0.0, WIDTH))


func trigger_shake(strength: float = 14.0) -> void:
	_shake_strength = maxf(_shake_strength, strength)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if not Global.is_paused:
		_time += delta
	var speed: float = 110.0 + float(Global.level - 1) * 22.0
	if Global.is_playing and not Global.is_paused:
		_scroll_y = fmod(_scroll_y + speed * delta, GRID_STEP)
	elif not Global.is_playing:
		_scroll_y = fmod(_scroll_y + 35.0 * delta, GRID_STEP)

	if _shake_strength > 0.1 and not Global.is_paused:
		_shake_strength = lerpf(_shake_strength, 0.0, delta * 12.0)
		position = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		_shake_strength = 0.0
		position = Vector2.ZERO

	queue_redraw()


func _draw() -> void:
	var channel_col: Color = Global.get_channel_color(Global.active_channel)

	# --- Vertical gradient void (24 strips), tinted by active channel ---
	var top_col := Color(0.045, 0.05, 0.11, 1.0).lerp(channel_col, 0.10)
	var bot_col := Color(0.015, 0.02, 0.045, 1.0).lerp(channel_col, 0.05)
	var strips: int = 14
	var strip_h: float = (HEIGHT + 80.0) / float(strips)
	for i in range(strips):
		var t: float = float(i) / float(strips - 1)
		draw_rect(Rect2(-40.0, -40.0 + float(i) * strip_h, WIDTH + 80.0, strip_h + 1.0),
			top_col.lerp(bot_col, t), true)

	# --- Aurora bands drifting diagonally ---
	for b in range(3):
		var band_col := channel_col
		var other: Color = Global.get_channel_color((Global.active_channel + b + 1) % 3)
		band_col = band_col.lerp(other, float(b) * 0.35)
		band_col.a = 0.075 - float(b) * 0.018
		var base_y: float = 260.0 + float(b) * 520.0
		var pts := PackedVector2Array()
		var x: float = -60.0
		while x <= WIDTH + 60.0:
			var yy: float = base_y + sin(x * 0.004 + _time * (0.5 + float(b) * 0.22) + float(b) * 2.1) * 46.0
			pts.append(Vector2(x, yy))
			x += 90.0
		var rev := PackedVector2Array(pts)
		rev.reverse()
		for p in rev:
			pts.append(p + Vector2(0.0, 128.0))
		draw_colored_polygon(pts, band_col)

	# --- Twinkling starfield ---
	for i in range(STAR_COUNT):
		var sy: float = fmod(_star_y[i] + _time * (26.0 + float(i % 5) * 7.0), HEIGHT)
		var tw: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * 2.0 + float(i) * 1.7))
		var scol := Color(1.0, 1.0, 1.0, 0.5 * tw)
		if i % 7 == 0:
			scol = Color(channel_col.r, channel_col.g, channel_col.b, 0.65 * tw)
		elif i % 11 == 0:
			scol = Color(1.0, 0.9, 0.55, 0.6 * tw)
		draw_circle(Vector2(_star_x[i], sy), _star_s[i], scol)

	# --- Horizon glow where hazards pour in ---
	for i in range(6):
		var ga: float = 0.09 * (1.0 - float(i) / 6.0)
		var gcol := Color(channel_col.r, channel_col.g, channel_col.b, ga)
		draw_rect(Rect2(-40.0, -40.0 + float(i) * 34.0, WIDTH + 80.0, 34.0), gcol, true)

	# --- Scrolling grid ---
	var line_col := Color(0.45, 0.55, 0.90, 0.17)
	var gx: float = 0.0
	while gx <= WIDTH:
		draw_line(Vector2(gx, 0.0), Vector2(gx, HEIGHT), line_col, 2.0)
		gx += GRID_STEP
	var major_col := Color(0.45, 0.55, 0.90, 0.24)
	gx = 0.0
	while gx <= WIDTH:
		draw_line(Vector2(gx, 0.0), Vector2(gx, HEIGHT), major_col, 3.0)
		gx += GRID_STEP * 3.0
	var gy: float = _scroll_y
	while gy <= HEIGHT:
		draw_line(Vector2(0.0, gy), Vector2(WIDTH, gy), line_col, 2.0)
		gy += GRID_STEP

	# --- Dashed lane guides (3-lane readability) ---
	var lane_col := Color(1.0, 1.0, 1.0, 0.19)
	for lane_x in [360.0, 720.0]:
		var dash_y: float = -40.0 + fmod(_scroll_y * 2.0, 110.0)
		while dash_y < HEIGHT:
			draw_line(Vector2(lane_x, dash_y), Vector2(lane_x, dash_y + 64.0), lane_col, 3.5)
			dash_y += 110.0

	# --- Fever / high-wave speed streaks ---
	if Global.fever_active or Global.level >= 4:
		var streak_col := Color(1.0, 1.0, 1.0, 0.13)
		for i in range(STREAK_COUNT):
			var len_y: float = 120.0 + float(i % 4) * 45.0
			var yy2: float = fmod(float(i) * 240.0 + _time * 1500.0, HEIGHT + 300.0) - 150.0
			draw_line(Vector2(_streak_x[i], yy2), Vector2(_streak_x[i], yy2 + len_y),
				streak_col, 3.5)

	# --- Low-HP danger edges ---
	if Global.is_playing and Global.hp == 1:
		var pulse: float = 0.13 + 0.07 * sin(_time * 6.0)
		var dcol := Color(1.0, 0.12, 0.22, pulse)
		draw_rect(Rect2(0.0, 0.0, 14.0, HEIGHT), dcol, true)
		draw_rect(Rect2(WIDTH - 14.0, 0.0, 14.0, HEIGHT), dcol, true)
