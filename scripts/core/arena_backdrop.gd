extends Node2D
class_name ArenaBackdrop

## Procedural scrolling neon grid backdrop for Chromatic Drift.

const WIDTH: float = 1080.0
const HEIGHT: float = 1920.0
const GRID_STEP: float = 120.0

var _scroll_y: float = 0.0
var _shake_strength: float = 0.0


func trigger_shake(strength: float = 14.0) -> void:
	_shake_strength = maxf(_shake_strength, strength)


func _process(delta: float) -> void:
	var speed: float = 110.0 + float(Global.level - 1) * 22.0
	if Global.is_playing:
		_scroll_y = fmod(_scroll_y + speed * delta, GRID_STEP)
	else:
		_scroll_y = fmod(_scroll_y + 35.0 * delta, GRID_STEP)

	if _shake_strength > 0.1:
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
	draw_rect(Rect2(-40.0, -40.0, WIDTH + 80.0, HEIGHT + 80.0), Color(0.028, 0.032, 0.07, 1.0), true)

	var line_col: Color = Global.get_channel_color(Global.active_channel)
	line_col.a = 0.11

	var x: float = 0.0
	while x <= WIDTH:
		draw_line(Vector2(x, 0.0), Vector2(x, HEIGHT), line_col, 1.5)
		x += GRID_STEP

	var y: float = _scroll_y
	while y <= HEIGHT:
		draw_line(Vector2(0.0, y), Vector2(WIDTH, y), line_col, 1.5)
		y += GRID_STEP
