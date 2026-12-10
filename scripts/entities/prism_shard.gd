extends Area2D
class_name PrismShard

## Collectible shard / powerup pickup. Kinds are shape-coded:
##   0 normal diamond (combo + score)
##   1 heal cross "+" (restore 1 shield; acts as mini-magnet when full)
##   2 magnet horseshoe (pulls shards to you for 8s)
##   3 chrono clock (3s slow-mo)
##   4 nova star (clears every hazard on screen)
## chain_id >= 0 links shards into a risk-reward chain formation.

const KIND_NORMAL: int = 0
const KIND_HEAL: int = 1
const KIND_MAGNET: int = 2
const KIND_CHRONO: int = 3
const KIND_NOVA: int = 4

var velocity: Vector2 = Vector2(0.0, 260.0)
var kind: int = KIND_NORMAL
var chain_id: int = -1

var _angle: float = 0.0
var _collected: bool = false
var _age: float = 0.0


func setup(p_pos: Vector2, p_vel: Vector2, p_kind: int = KIND_NORMAL,
		p_chain_id: int = -1) -> void:
	position = p_pos
	velocity = p_vel
	kind = p_kind
	chain_id = p_chain_id
	if kind != KIND_NORMAL:
		scale = Vector2(1.35, 1.35)


func collect() -> void:
	if _collected:
		return
	_collected = true
	set_deferred("monitoring", false)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", scale * 1.8, 0.16)
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	tween.chain().tween_callback(queue_free)


func get_kind_color() -> Color:
	match kind:
		KIND_HEAL:
			return Color(0.35, 1.0, 0.55, 1.0)
		KIND_MAGNET:
			return Color(0.55, 0.65, 1.0, 1.0)
		KIND_CHRONO:
			return Color(0.75, 0.55, 1.0, 1.0)
		KIND_NOVA:
			return Color(1.0, 0.62, 0.18, 1.0)
		_:
			return Color(1.0, 0.96, 0.55, 1.0)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if not Global.is_playing or Global.is_paused:
		return
	_age += delta
	_angle += delta * 2.8

	# Magnet pull: during a magnet burst, nearby shards steer to the player.
	if Global.magnet_time_left > 0.0 and kind == KIND_NORMAL:
		var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if player:
			var to_player: Vector2 = player.global_position - global_position
			var dist: float = to_player.length()
			if dist < 340.0 and dist > 1.0:
				var target_vel: Vector2 = to_player / dist * 620.0
				velocity = velocity.lerp(target_vel, delta * 3.2)

	position += velocity * delta
	queue_redraw()
	if position.y > 2060.0 or position.y < -260.0 or position.x < -200.0 or position.x > 1280.0:
		queue_free()


func _draw() -> void:
	var col: Color = get_kind_color()
	var pulse: float = 0.5 + 0.5 * sin(_age * 5.0)

	# Halo
	var halo := col
	halo.a = 0.055 + pulse * 0.035
	draw_circle(Vector2.ZERO, 30.0 + pulse * 5.0, halo)
	draw_arc(Vector2.ZERO, 24.0 + pulse * 2.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.28), 2.5)

	match kind:
		KIND_HEAL:
			_draw_heal(col)
		KIND_MAGNET:
			_draw_magnet(col)
		KIND_CHRONO:
			_draw_chrono(col)
		KIND_NOVA:
			_draw_nova(col)
		_:
			_draw_normal(col)

	# Orbiting sparkles
	for i in range(3):
		var a: float = _angle * 1.7 + float(i) * TAU / 3.0
		var sp: Vector2 = Vector2(cos(a), sin(a)) * 40.0
		var scol := col
		scol.a = 0.9
		draw_circle(sp, 3.5, scol)


func _diamond_pts(radius: float, angle: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(4):
		var a: float = angle + float(i) * (PI * 0.5)
		var r: float = radius if i % 2 == 0 else radius * 0.62
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


func _draw_normal(col: Color) -> void:
	var pts: PackedVector2Array = _diamond_pts(24.0, _angle)
	draw_colored_polygon(pts, col)
	var inner: PackedVector2Array = _diamond_pts(10.0, _angle)
	draw_colored_polygon(inner, Color(1.0, 1.0, 1.0, 0.95))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 3.5)
	draw_circle(Vector2.ZERO, 5.0, Color.WHITE)


func _draw_heal(col: Color) -> void:
	draw_circle(Vector2.ZERO, 20.0, col)
	draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 32, Color.WHITE, 4.5)
	var dark := Color(0.03, 0.10, 0.05, 0.9)
	draw_rect(Rect2(-5.5, -14.0, 11.0, 28.0), dark, true)
	draw_rect(Rect2(-14.0, -5.5, 28.0, 11.0), dark, true)


func _draw_magnet(col: Color) -> void:
	# Horseshoe: thick top arc + two tips.
	draw_arc(Vector2.ZERO, 14.0, PI, TAU, 24, col, 9.0)
	draw_rect(Rect2(-19.0, -2.0, 10.0, 17.0), col, true)
	draw_rect(Rect2(9.0, -2.0, 10.0, 17.0), col, true)
	draw_rect(Rect2(-19.0, 10.0, 10.0, 6.0), Color.WHITE, true)
	draw_rect(Rect2(9.0, 10.0, 10.0, 6.0), Color.WHITE, true)


func _draw_chrono(col: Color) -> void:
	draw_circle(Vector2.ZERO, 19.0, col)
	draw_arc(Vector2.ZERO, 19.0, 0.0, TAU, 36, Color.WHITE, 4.5)
	var dark := Color(0.08, 0.05, 0.14, 0.95)
	var hand_a: float = _angle * 0.7
	draw_line(Vector2.ZERO, Vector2(cos(hand_a), sin(hand_a)) * 11.0, dark, 4.0)
	draw_line(Vector2.ZERO, Vector2(cos(hand_a + PI * 0.6), sin(hand_a + PI * 0.6)) * 15.0, dark, 3.0)
	draw_circle(Vector2.ZERO, 3.0, dark)


func _draw_nova(col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(8):
		var a: float = _angle * 0.8 + float(i) * TAU / 8.0
		var r: float = 27.0 if i % 2 == 0 else 12.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 3.5)
	draw_circle(Vector2.ZERO, 7.0, Color.WHITE)
