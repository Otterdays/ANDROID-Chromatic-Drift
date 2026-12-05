extends Area2D
class_name PrismShard

## Collectible Prism Shard that boosts score and combo multiplier.

var velocity: Vector2 = Vector2(0.0, 260.0)
var _angle: float = 0.0
var _collected: bool = false


func setup(p_pos: Vector2, p_vel: Vector2) -> void:
	position = p_pos
	velocity = p_vel


func collect() -> void:
	if _collected:
		return
	_collected = true
	set_deferred("monitoring", false)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.8, 1.8), 0.16)
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	tween.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	if not Global.is_playing:
		return
	_angle += delta * 2.8
	position += velocity * delta
	queue_redraw()
	if position.y > 2060.0:
		queue_free()


func _draw() -> void:
	var pts := PackedVector2Array()
	var outer_r: float = 20.0
	for i in range(4):
		var a: float = _angle + float(i) * (PI * 0.5)
		pts.append(Vector2(cos(a), sin(a)) * outer_r)

	draw_colored_polygon(pts, Color(1.0, 0.96, 0.55, 0.95))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 3.0)
	draw_circle(Vector2.ZERO, 6.0, Color.WHITE)
