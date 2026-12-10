extends Area2D
class_name PlayerCore

## One-thumb controlled Prism Core.
## Drag anywhere to steer; tap (or press Space/Right-Click) to phase-shift R/G/B.
## Overlap resolution polls every physics tick (not just on entry), so shifting
## inside a bar or camping in one after invulnerability expires resolves
## honestly. A 0.12s grace after each shift prevents insta-hits when you
## phase-shift while already overlapping a bar.
## Passing through a matched hazard = Phase Graze. Skimming a mismatched
## hazard's edge = Skim bonus (dashed ring shows the skim radius).

signal signal_phase_shifted(new_channel: int)
signal signal_damaged()
signal signal_grazed(world_pos: Vector2, channel: int, gained: int)
signal signal_skimmed(world_pos: Vector2, channel: int, gained: int)
signal signal_shard_collected(world_pos: Vector2, kind: int, gained: int)
signal signal_chain_completed(world_pos: Vector2)
signal signal_powerup_collected(world_pos: Vector2, kind: int)

const ARENA_SIZE: Vector2 = Vector2(1080.0, 1920.0)
const MARGIN: float = 70.0
const KEYBOARD_SPEED: float = 900.0
const TAP_MAX_DIST: float = 20.0
const TAP_MAX_TIME: float = 0.20
const SKIM_RADIUS: float = 46.0
const SHIFT_GRACE: float = 0.09

var _touch_active: bool = false
var _touch_index: int = -1
var _press_start_pos: Vector2 = Vector2.ZERO
var _press_current_pos: Vector2 = Vector2.ZERO
var _press_elapsed: float = 0.0

var _invuln_timer: float = 0.0
var _shift_grace: float = 0.0
var _pulse_radius: float = 0.0
var _pulse_alpha: float = 0.0
var _orbit_angle: float = 0.0
var _time: float = 0.0
var _velocity: Vector2 = Vector2.ZERO
var _trail_points: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	add_to_group("player")
	reset_player()


func reset_player() -> void:
	visible = true
	position = Vector2(ARENA_SIZE.x * 0.5, ARENA_SIZE.y * 0.72)
	_invuln_timer = 0.0
	_shift_grace = 0.0
	_pulse_radius = 0.0
	_pulse_alpha = 0.0
	_trail_points.clear()
	_touch_active = false
	_touch_index = -1
	_velocity = Vector2.ZERO
	queue_redraw()


func trigger_phase_pulse() -> void:
	_pulse_radius = 32.0
	_pulse_alpha = 0.9


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_orbit_angle += delta * 3.2
	_time += delta
	if _touch_active:
		_press_elapsed += delta

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(_invuln_timer - delta, 0.0)
	if _shift_grace > 0.0:
		_shift_grace = maxf(_shift_grace - delta, 0.0)

	if _pulse_alpha > 0.0:
		_pulse_radius += delta * 420.0
		_pulse_alpha = maxf(_pulse_alpha - delta * 2.6, 0.0)

	if not _touch_active:
		_velocity = _velocity.lerp(Vector2.ZERO, delta * 4.0)

	if Global.is_playing and not Global.is_paused:
		_handle_keyboard_fallback(delta)
		_update_trail()
		_update_skim()

	queue_redraw()


func _physics_process(_delta: float) -> void:
	if not Global.is_playing or Global.is_paused:
		return
	for area in get_overlapping_areas():
		_resolve_area(area)
		if not Global.is_playing:
			return


func _handle_keyboard_fallback(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		dir.y += 1.0

	if dir != Vector2.ZERO:
		_velocity = _velocity.lerp(dir.normalized() * KEYBOARD_SPEED, delta * 10.0)
		position += dir.normalized() * KEYBOARD_SPEED * delta
		_clamp_position()


func _is_tap() -> bool:
	return _press_current_pos.distance_to(_press_start_pos) <= TAP_MAX_DIST \
		and _press_elapsed <= TAP_MAX_TIME


func _unhandled_input(event: InputEvent) -> void:
	if not Global.is_playing or Global.is_paused:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _touch_active and touch.index != _touch_index:
				# Second thumb = instant phase shift; drag keeps steering.
				_trigger_phase_shift()
			elif not _touch_active:
				_touch_active = true
				_touch_index = touch.index
				_press_start_pos = touch.position
				_press_current_pos = touch.position
				_press_elapsed = 0.0
		elif touch.canceled:
			_touch_active = false
			_touch_index = -1
		elif not touch.pressed and _touch_active and touch.index == _touch_index:
			if _is_tap():
				_trigger_phase_shift()
			_touch_active = false
			_touch_index = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _touch_active and drag.index == _touch_index:
			_press_current_pos = drag.position
			_velocity = _velocity.lerp(drag.relative * 14.0, 0.35)
			position += drag.relative * 1.08
			_clamp_position()

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_trigger_phase_shift()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_touch_active = true
				_press_start_pos = mb.position
				_press_current_pos = mb.position
				_press_elapsed = 0.0
			else:
				if _touch_active and _is_tap():
					_trigger_phase_shift()
				_touch_active = false

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _touch_active and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_press_current_pos = mm.position
			_velocity = _velocity.lerp(mm.relative * 14.0, 0.35)
			position += mm.relative * 1.08
			_clamp_position()

	elif event.is_action_pressed("ui_accept"):
		_trigger_phase_shift()


func _trigger_phase_shift() -> void:
	var new_ch: int = Global.cycle_channel()
	_shift_grace = SHIFT_GRACE
	trigger_phase_pulse()
	signal_phase_shifted.emit(new_ch)


func _clamp_position() -> void:
	position.x = clampf(position.x, MARGIN, ARENA_SIZE.x - MARGIN)
	position.y = clampf(position.y, 220.0, ARENA_SIZE.y - 180.0)


func _update_trail() -> void:
	_trail_points.append(position)
	if _trail_points.size() > 16:
		_trail_points.remove_at(0)


func _update_skim() -> void:
	if _invuln_timer > 0.0:
		return
	for node in get_tree().get_nodes_in_group("hazard"):
		var hazard := node as HazardBar
		if hazard == null:
			continue
		if hazard.channel == Global.active_channel:
			continue
		if hazard.near_missed or hazard._grazed:
			continue
		var vel_len: float = hazard.velocity.length()
		if vel_len < 1.0:
			continue
		var rel: Vector2 = global_position - hazard.global_position
		var actual := Rect2(-hazard.bar_size * 0.5, hazard.bar_size)
		if actual.has_point(rel):
			continue
		if not actual.grow(SKIM_RADIUS).has_point(rel):
			continue
		if rel.dot(hazard.velocity / vel_len) <= 0.0:
			continue
		if hazard.mark_near_miss():
			var gained: int = 75 * Global.get_score_mult()
			Global.add_score(75)
			Global.refresh_combo_timer()
			Global.add_fever(12.0)
			Global.record_graze()
			signal_skimmed.emit(global_position, hazard.channel, gained)


func _resolve_area(area: Area2D) -> void:
	if not Global.is_playing or Global.is_paused:
		return

	if area.is_in_group("shard"):
		if bool(area.get("_collected")):
			return
		var kind: int = int(area.get("kind"))
		var chain_id: int = int(area.get("chain_id"))
		var gained: int = 0
		Global.record_shard()
		match kind:
			PrismShard.KIND_HEAL:
				if Global.heal(1):
					gained = 150 * Global.get_score_mult()
					Global.add_score(150)
					Global.add_fever(8.0)
				else:
					Global.activate_magnet(4.0)
					gained = 100 * Global.get_score_mult()
					Global.add_score(100)
				Global.refresh_combo_timer()
			PrismShard.KIND_MAGNET:
				Global.activate_magnet(Global.MAGNET_DURATION)
				gained = 100 * Global.get_score_mult()
				Global.add_score(100)
				Global.add_fever(6.0)
				Global.refresh_combo_timer()
			PrismShard.KIND_CHRONO, PrismShard.KIND_NOVA:
				gained = 75 * Global.get_score_mult()
				Global.add_score(75)
				Global.refresh_combo_timer()
				signal_powerup_collected.emit(global_position, kind)
			_:
				gained = 100 * Global.get_score_mult()
				Global.add_score(100)
				Global.increment_combo()
				Global.add_fever(14.0)
				if chain_id >= 0 and Global.register_chain_shard(chain_id):
					Global.add_flat_score(500)
					Global.refresh_combo_timer()
					Global.add_fever(20.0)
					signal_chain_completed.emit(global_position)
		signal_shard_collected.emit(global_position, kind, gained)
		if area.has_method("collect"):
			area.collect()
		return

	if area.is_in_group("hazard"):
		var hazard_channel: int = int(area.get("channel"))
		if hazard_channel == Global.active_channel:
			if area.has_method("mark_grazed") and area.mark_grazed():
				var gained2: int = 40 * Global.get_score_mult()
				Global.add_score(40)
				Global.refresh_combo_timer()
				Global.add_fever(10.0)
				Global.record_graze()
				signal_grazed.emit(global_position, hazard_channel, gained2)
		elif _invuln_timer <= 0.0 and _shift_grace <= 0.0:
			_invuln_timer = 0.95
			Global.apply_damage(1)
			signal_damaged.emit()


func _draw() -> void:
	var ch_color: Color = Global.get_channel_color(Global.active_channel)

	# Motion trail (local space, drawn unrotated)
	var count: int = _trail_points.size()
	for i in range(count):
		var t: float = float(i + 1) / float(maxi(count, 1))
		var local_pt: Vector2 = _trail_points[i] - position
		var trail_col := ch_color
		trail_col.a *= t * 0.48
		draw_circle(local_pt, 19.0 * t, trail_col)
		if i == count - 1 and count > 2:
			var core_col := Color(1.0, 1.0, 1.0, 0.35 * t)
			draw_circle(local_pt, 8.0 * t, core_col)

	# Phase-shift shockwave ring
	if _pulse_alpha > 0.0:
		var ring_col := ch_color
		ring_col.a = _pulse_alpha
		draw_arc(Vector2.ZERO, _pulse_radius, 0.0, TAU, 36, ring_col, 5.0)
		var white_ring := Color(1.0, 1.0, 1.0, _pulse_alpha * 0.5)
		draw_arc(Vector2.ZERO, _pulse_radius * 0.82, 0.0, TAU, 36, white_ring, 2.0)

	# Skim radius guide (dashed, rotates slowly)
	if Global.is_playing and _invuln_timer <= 0.0:
		var skim_col := Color(1.0, 1.0, 1.0, 0.30)
		for i in range(8):
			var a0: float = _time * 0.8 + float(i) * TAU / 8.0
			draw_arc(Vector2.ZERO, SKIM_RADIUS, a0, a0 + 0.50, 8, skim_col, 3.0)

	var body_col := ch_color

	# Body, stretched along velocity
	var speed: float = _velocity.length()
	var stretch: float = clampf(speed / 1600.0, 0.0, 0.38)
	if speed > 60.0:
		draw_set_transform(Vector2.ZERO, _velocity.angle(),
			Vector2(1.0 + stretch, 1.0 - stretch * 0.45))

	var pulse: float = 0.5 + 0.5 * sin(_time * 4.5)
	for layer in range(3):
		var halo := body_col
		halo.a = [0.05, 0.09, 0.14][layer]
		draw_circle(Vector2.ZERO, 66.0 - float(layer) * 12.0 + pulse * 3.0, halo)

	# Engine flame opposite motion (local -X after transform)
	if speed > 140.0:
		var flick: float = 1.0 + 0.3 * sin(_time * 34.0)
		var flame_pts := PackedVector2Array([
			Vector2(-28.0, -10.0),
			Vector2(-60.0 * flick, 0.0),
			Vector2(-28.0, 10.0),
		])
		var flame_col := body_col.lerp(Color.WHITE, 0.55)
		flame_col.a = 0.85
		draw_colored_polygon(flame_pts, flame_col)

	# Rotating prism triangle + white inner triangle
	var tri_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	for i in range(3):
		var a: float = _orbit_angle * 0.7 + float(i) * TAU / 3.0 - PI * 0.5
		tri_pts.append(Vector2(cos(a), sin(a)) * 31.0)
		var a2: float = -_orbit_angle * 0.7 + float(i) * TAU / 3.0 - PI * 0.5
		inner_pts.append(Vector2(cos(a2), sin(a2)) * 15.0)
	draw_colored_polygon(tri_pts, body_col)
	draw_colored_polygon(inner_pts, Color(1.0, 1.0, 1.0, 0.9))

	# Crisp shield ring
	draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 32, body_col, 5.0)

	# Invulnerability: rotating dashed shield segments (steady, no blink --
	# blinking confuses with phased/ghostly hazards).
	if _invuln_timer > 0.0:
		var shield_col := Color(1.0, 1.0, 1.0, 0.85)
		for i in range(3):
			var sa: float = _time * 3.0 + float(i) * TAU / 3.0
			draw_arc(Vector2.ZERO, 41.0, sa, sa + 1.15, 14, shield_col, 4.5)

	# Channel pips: individually R/G/B colored; active is large w/ white ring,
	# next-up is medium (teaches the cycle order at a glance).
	for i in range(3):
		var ang: float = _orbit_angle + (TAU / 3.0) * float(i)
		var pip_pos := Vector2(cos(ang), sin(ang)) * 47.0
		var pip_col: Color = Global.get_channel_color(i)
		var pip_r: float = 5.5
		if i == Global.active_channel:
			pip_r = 8.5
			draw_arc(pip_pos, 13.0, 0.0, TAU, 20, Color.WHITE, 3.0)
		elif i == Global.get_next_channel(Global.active_channel):
			pip_r = 6.5
			draw_arc(pip_pos, 11.0, 0.0, TAU, 20, pip_col, 2.5)
		draw_circle(pip_pos, pip_r, pip_col)

	# White core
	draw_circle(Vector2.ZERO, 10.5, Color.WHITE)
	draw_circle(Vector2.ZERO, 5.5, body_col)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
