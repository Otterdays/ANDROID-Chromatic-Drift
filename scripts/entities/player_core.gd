extends Area2D
class_name PlayerCore

## One-thumb controlled Prism Core.
## Drag anywhere to steer; tap (or press Space/Right-Click) to phase-shift R/G/B.

signal signal_phase_shifted(new_channel: int)
signal signal_damaged()
signal signal_grazed(world_pos: Vector2, channel: int)
signal signal_shard_collected(world_pos: Vector2)

const ARENA_SIZE: Vector2 = Vector2(1080.0, 1920.0)
const MARGIN: float = 54.0
const KEYBOARD_SPEED: float = 820.0
const TAP_MAX_DIST: float = 22.0
const TAP_MAX_TIME: float = 0.28

var _touch_active: bool = false
var _touch_index: int = -1
var _press_start_pos: Vector2 = Vector2.ZERO
var _press_total_dist: float = 0.0
var _press_elapsed: float = 0.0

var _invuln_timer: float = 0.0
var _pulse_radius: float = 0.0
var _pulse_alpha: float = 0.0
var _orbit_angle: float = 0.0
var _trail_points: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	reset_player()


func reset_player() -> void:
	position = Vector2(ARENA_SIZE.x * 0.5, ARENA_SIZE.y * 0.72)
	_invuln_timer = 0.0
	_pulse_radius = 0.0
	_pulse_alpha = 0.0
	_trail_points.clear()
	_touch_active = false
	_touch_index = -1
	queue_redraw()


func _process(delta: float) -> void:
	_orbit_angle += delta * 3.2
	if _touch_active:
		_press_elapsed += delta

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(_invuln_timer - delta, 0.0)

	if _pulse_alpha > 0.0:
		_pulse_radius += delta * 420.0
		_pulse_alpha = maxf(_pulse_alpha - delta * 2.6, 0.0)

	if Global.is_playing:
		_handle_keyboard_fallback(delta)
		_update_trail()

	queue_redraw()


func _handle_keyboard_fallback(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		dir.x += 1.0
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		dir.y -= 1.0
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		dir.y += 1.0

	if dir != Vector2.ZERO:
		position += dir.normalized() * KEYBOARD_SPEED * delta
		_clamp_position()


func _unhandled_input(event: InputEvent) -> void:
	if not Global.is_playing:
		return

	# Touch input (Android primary)
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and not _touch_active:
			_touch_active = true
			_touch_index = touch.index
			_press_start_pos = touch.position
			_press_total_dist = 0.0
			_press_elapsed = 0.0
		elif not touch.pressed and _touch_active and touch.index == _touch_index:
			if _press_total_dist <= TAP_MAX_DIST and _press_elapsed <= TAP_MAX_TIME:
				_trigger_phase_shift()
			_touch_active = false
			_touch_index = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _touch_active and drag.index == _touch_index:
			_press_total_dist += drag.relative.length()
			position += drag.relative * 1.15
			_clamp_position()

	# Mouse fallback (Desktop testing)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_trigger_phase_shift()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_touch_active = true
				_press_start_pos = mb.position
				_press_total_dist = 0.0
				_press_elapsed = 0.0
			else:
				if _touch_active and _press_total_dist <= TAP_MAX_DIST and _press_elapsed <= TAP_MAX_TIME:
					_trigger_phase_shift()
				_touch_active = false

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _touch_active and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_press_total_dist += mm.relative.length()
			position += mm.relative
			_clamp_position()

	# Keyboard phase-shift
	elif event.is_action_pressed("ui_accept"):
		_trigger_phase_shift()


func _trigger_phase_shift() -> void:
	var new_ch: int = Global.cycle_channel()
	_pulse_radius = 28.0
	_pulse_alpha = 0.9
	signal_phase_shifted.emit(new_ch)


func _clamp_position() -> void:
	position.x = clampf(position.x, MARGIN, ARENA_SIZE.x - MARGIN)
	position.y = clampf(position.y, 170.0, ARENA_SIZE.y - 140.0)


func _update_trail() -> void:
	_trail_points.append(position)
	if _trail_points.size() > 14:
		_trail_points.remove_at(0)


func _on_area_entered(area: Area2D) -> void:
	if not Global.is_playing:
		return

	if area.is_in_group("shard"):
		Global.increment_combo()
		Global.add_score(100)
		signal_shard_collected.emit(area.global_position)
		if area.has_method("collect"):
			area.collect()
		return

	if area.is_in_group("hazard"):
		var hazard_channel: int = int(area.get("channel"))
		if hazard_channel == Global.active_channel:
			if area.has_method("mark_grazed") and area.mark_grazed():
				Global.add_score(25)
				signal_grazed.emit(global_position, hazard_channel)
		elif _invuln_timer <= 0.0:
			_invuln_timer = 1.15
			Global.apply_damage(1)
			signal_damaged.emit()


func _draw() -> void:
	var ch_color: Color = Global.get_channel_color(Global.active_channel)

	# Blink during invulnerability frames
	if _invuln_timer > 0.0 and int(_invuln_timer * 18.0) % 2 == 0:
		ch_color.a = 0.3

	# Motion trail (drawn in local space relative to current position)
	var count: int = _trail_points.size()
	for i in range(count):
		var t: float = float(i + 1) / float(maxi(count, 1))
		var local_pt: Vector2 = _trail_points[i] - position
		var trail_col := ch_color
		trail_col.a *= t * 0.28
		draw_circle(local_pt, 16.0 * t, trail_col)

	# Phase shift expanding ring
	if _pulse_alpha > 0.0:
		var ring_col := ch_color
		ring_col.a = _pulse_alpha
		draw_arc(Vector2.ZERO, _pulse_radius, 0.0, TAU, 40, ring_col, 4.0)

	# Outer glow halo
	var halo := ch_color
	halo.a *= 0.22
	draw_circle(Vector2.ZERO, 40.0, halo)

	# Crisp shield ring
	draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 36, ch_color, 5.0)

	# Rotating orbital pips (3 pips for prism feel)
	for i in range(3):
		var ang: float = _orbit_angle + (TAU / 3.0) * float(i)
		var pip_pos := Vector2(cos(ang), sin(ang)) * 36.0
		draw_circle(pip_pos, 4.5, ch_color)

	# Inner white core
	draw_circle(Vector2.ZERO, 13.0, Color.WHITE)
