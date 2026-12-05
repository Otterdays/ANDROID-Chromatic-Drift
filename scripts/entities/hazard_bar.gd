extends Area2D
class_name HazardBar

## Color-channel hazard bar.
## Solid & dangerous when its channel != Global.active_channel.
## Hollow wireframe & harmless (Phase Graze!) when its channel == Global.active_channel.

var channel: int = Global.Channel.RED
var velocity: Vector2 = Vector2(0.0, 340.0)
var bar_size: Vector2 = Vector2(260.0, 34.0)
var _grazed: bool = false
var _graze_flash: float = 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func setup(p_channel: int, p_pos: Vector2, p_vel: Vector2, p_size: Vector2) -> void:
	channel = p_channel
	position = p_pos
	velocity = p_vel
	bar_size = p_size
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


func _process(delta: float) -> void:
	if not Global.is_playing:
		return

	position += velocity * delta
	if _graze_flash > 0.0:
		_graze_flash = maxf(_graze_flash - delta * 4.0, 0.0)

	queue_redraw()

	if position.y > 2080.0 or position.y < -200.0 or position.x < -450.0 or position.x > 1530.0:
		queue_free()


func _draw() -> void:
	var col: Color = Global.get_channel_color(channel)
	var rect := Rect2(-bar_size * 0.5, bar_size)
	var is_phased: bool = (channel == Global.active_channel)

	if is_phased:
		# Safe to pass through: hollow dashed/translucent outline
		var fill_col := col
		fill_col.a = 0.08 + _graze_flash * 0.25
		draw_rect(rect, fill_col, true)
		var border_col := col
		border_col.a = 0.45 + _graze_flash * 0.55
		draw_rect(rect, border_col, false, 3.0)
	else:
		# Solid hazard: bright neon fill + crisp white inner highlight
		var glow_rect := rect.grow(6.0)
		var glow_col := col
		glow_col.a = 0.22
		draw_rect(glow_rect, glow_col, true)
		draw_rect(rect, col, true)
		var core_rect := rect.grow(-6.0)
		if core_rect.size.x > 4.0 and core_rect.size.y > 4.0:
			draw_rect(core_rect, Color(1.0, 1.0, 1.0, 0.35), true)

	# Channel letter badge for instant readability & accessibility
	var font: Font = ThemeDB.fallback_font
	var tag: String = Global.get_channel_tag(channel)
	var text_col: Color = col if is_phased else Color(0.05, 0.05, 0.1, 0.9)
	draw_string(font, Vector2(-7.0, 7.0), tag, HORIZONTAL_ALIGNMENT_CENTER, -1, 20, text_col)
