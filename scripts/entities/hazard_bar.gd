extends Area2D
class_name HazardBar

## Color-channel hazard bar.
## Solid & dangerous when its channel != Global.active_channel.
## Hollow dashed & harmless (Phase Graze!) when matched.
## Channel is shape-coded too (RED triangle / GREEN diamond / BLUE circle),
## repeated along the bar, so readability never depends on color alone.
## Kinds: 0 normal, 1 drifter (sine weave, wave 4+).
## demo_mode lets the main menu attract mode animate decorative bars.

var channel: int = Global.Channel.RED
var velocity: Vector2 = Vector2(0.0, 340.0)
var bar_size: Vector2 = Vector2(260.0, 34.0)
var kind: int = 0
var demo_mode: bool = false

var _grazed: bool = false
var near_missed: bool = false
var _graze_flash: float = 0.0
var _age: float = 0.0
var _base_x: float = 0.0
var _font: Font = null

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_font = ThemeDB.fallback_font


func setup(p_channel: int, p_pos: Vector2, p_vel: Vector2, p_size: Vector2,
		p_kind: int = 0) -> void:
	channel = p_channel
	position = p_pos
	velocity = p_vel
	bar_size = p_size
	kind = p_kind
	_base_x = p_pos.x
	if collision_shape and collision_shape.shape is RectangleShape2D:
		var rect := collision_shape.shape.duplicate() as RectangleShape2D
		rect.size = bar_size
		collision_shape.shape = rect
	queue_redraw()


func mark_grazed() -> bool:
	if _grazed:
		return false
	_grazed = true
	_graze_flash = 1.0
	return true


func mark_near_miss() -> bool:
	if near_missed or _grazed:
		return false
	near_missed = true
	return true


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if Global.is_paused:
		return
	if not Global.is_playing and not demo_mode:
		return

	_age += delta
	position += velocity * delta
	if kind == 1:
		position.x = _base_x + sin(_age * 2.6) * 110.0
	if _graze_flash > 0.0:
		_graze_flash = maxf(_graze_flash - delta * 4.0, 0.0)

	queue_redraw()

	if position.y > 2080.0 or position.y < -200.0 or position.x < -450.0 or position.x > 1530.0:
		queue_free()


func _shape_points(center: Vector2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if channel == Global.Channel.RED:
		for i in range(3):
			var a: float = -PI * 0.5 + float(i) * TAU / 3.0
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
	elif channel == Global.Channel.GREEN:
		for i in range(4):
			var a: float = float(i) * TAU / 4.0 + PI * 0.25
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
	else:
		for i in range(20):
			var a: float = float(i) * TAU / 20.0
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
	return pts


func _draw_chevrons(rect: Rect2, col: Color) -> void:
	var dir := Vector2(0.0, 1.0)
	if absf(velocity.x) > absf(velocity.y):
		dir = Vector2(signf(velocity.x), 0.0)
	var right: Vector2 = dir.rotated(PI * 0.5)
	var spacing: float = 52.0
	var along: float = rect.size.length() * 0.5 - spacing
	var n_before: int = int(along / spacing)
	for i in range(-n_before, n_before + 1):
		if i == 0:
			continue
		var c: Vector2 = rect.get_center() + dir * (float(i) * spacing)
		if c.x < rect.position.x + 26.0 or c.x > rect.position.x + rect.size.x - 26.0:
			continue
		if c.y < rect.position.y + 24.0 or c.y > rect.position.y + rect.size.y - 24.0:
			continue
		var a_pt: Vector2 = c - dir * 9.0 - right * 9.0
		var b_pt: Vector2 = c + dir * 9.0
		var cc_pt: Vector2 = c - dir * 9.0 + right * 9.0
		draw_line(a_pt, b_pt, col, 4.0)
		draw_line(b_pt, cc_pt, col, 4.0)


func _draw_shape_repeats(rect: Rect2, col: Color) -> void:
	var count: int = int(bar_size.x / 170.0)
	for i in range(-count, count + 1):
		if i == 0:
			continue
		var c := Vector2(float(i) * 170.0, 0.0)
		if c.x < rect.position.x + 34.0 or c.x > rect.position.x + rect.size.x - 34.0:
			continue
		draw_colored_polygon(_shape_points(c, 9.0), col)


func _draw() -> void:
	var col: Color = Global.get_channel_color(channel)
	var rect := Rect2(-bar_size * 0.5, bar_size)
	var is_phased: bool = (channel == Global.active_channel)
	var spawn_frac: float = clampf(_age * 6.0, 0.25, 1.0)

	if is_phased:
		var fill_col := col
		fill_col.a = (0.07 + _graze_flash * 0.28) * spawn_frac
		draw_rect(rect, fill_col, true)
		var border_col := col
		border_col.a = (0.45 + _graze_flash * 0.55) * spawn_frac
		var dash: float = 20.0
		var gap: float = 13.0
		var x0: float = rect.position.x
		var x1: float = rect.position.x + rect.size.x
		var y0: float = rect.position.y
		var y1: float = rect.position.y + rect.size.y
		var sx: float = x0
		while sx < x1:
			var ex: float = minf(sx + dash, x1)
			draw_line(Vector2(sx, y0), Vector2(ex, y0), border_col, 3.0)
			draw_line(Vector2(sx, y1), Vector2(ex, y1), border_col, 3.0)
			sx += dash + gap
		var sy: float = y0
		while sy < y1:
			var ey: float = minf(sy + dash, y1)
			draw_line(Vector2(x0, sy), Vector2(x0, ey), border_col, 3.0)
			draw_line(Vector2(x1, sy), Vector2(x1, ey), border_col, 3.0)
			sy += dash + gap
		if _graze_flash > 0.05:
			var flash_col := col
			flash_col.a = _graze_flash * 0.7
			draw_rect(rect.grow(5.0), flash_col, false, 2.5)
		var chev_col := col
		chev_col.a = 0.45 * spawn_frac
		_draw_chevrons(rect, chev_col)
		var rep_col := col
		rep_col.a = 0.55 * spawn_frac
		_draw_shape_repeats(rect, rep_col)
	else:
		var pulse: float = 0.5 + 0.5 * sin(_age * 10.0)
		var glow_rect := rect.grow(7.0 + pulse * 3.0)
		var glow_col := col
		glow_col.a = (0.16 + pulse * 0.10) * spawn_frac
		draw_rect(glow_rect, glow_col, true)
		var fill := col
		fill.a = spawn_frac
		draw_rect(rect, fill, true)
		# Darkened inset + crisp white border (hue stays saturated/readable).
		var core_rect := rect.grow(-6.0)
		if core_rect.size.x > 4.0 and core_rect.size.y > 4.0:
			var core_col := col.darkened(0.28)
			core_col.a = spawn_frac
			draw_rect(core_rect, core_col, true)
		draw_rect(rect, Color(1.0, 1.0, 1.0, 0.85 * spawn_frac), false, 2.5)
		var chev_col := Color(0.02, 0.02, 0.06, 0.55 * spawn_frac)
		_draw_chevrons(rect, chev_col)
		var rep_col := Color(1.0, 1.0, 1.0, 0.75 * spawn_frac)
		_draw_shape_repeats(rect, rep_col)
		var cap_l := Color(col.r, col.g, col.b, spawn_frac).lerp(Color.WHITE, 0.35)
		draw_circle(Vector2(rect.position.x + 2.0, rect.get_center().y),
			bar_size.y * 0.5, cap_l)
		draw_circle(Vector2(rect.position.x + rect.size.x - 2.0, rect.get_center().y),
			bar_size.y * 0.5, cap_l)

	if kind == 1:
		var mcol := Color.WHITE
		mcol.a = 0.7 if not is_phased else 0.4
		var cy: float = rect.get_center().y
		var lx: float = rect.position.x - 16.0
		var rx: float = rect.position.x + rect.size.x + 16.0
		draw_line(Vector2(lx + 8.0, cy - 10.0), Vector2(lx, cy), mcol, 3.5)
		draw_line(Vector2(lx, cy), Vector2(lx + 8.0, cy + 10.0), mcol, 3.5)
		draw_line(Vector2(rx - 8.0, cy - 10.0), Vector2(rx, cy), mcol, 3.5)
		draw_line(Vector2(rx, cy), Vector2(rx - 8.0, cy + 10.0), mcol, 3.5)

	# Shape-coded badge with letter (readable at speed, color-independent)
	var badge_r: float = 18.0
	var shape_pts: PackedVector2Array = _shape_points(Vector2.ZERO, badge_r + 6.0)
	var shape_col := col
	shape_col.a = spawn_frac
	draw_colored_polygon(shape_pts, shape_col)
	var badge_bg := Color(0.03, 0.03, 0.08, 0.88 * spawn_frac)
	if is_phased:
		badge_bg.a = 0.45 * spawn_frac
	draw_circle(Vector2.ZERO, badge_r, badge_bg)
	if _font:
		var tag: String = Global.get_channel_tag(channel)
		var text_col: Color = col if is_phased else Color.WHITE
		text_col.a = spawn_frac
		draw_string(_font, Vector2(-bar_size.x * 0.5, 9.5), tag,
			HORIZONTAL_ALIGNMENT_CENTER, bar_size.x, 26, text_col)
