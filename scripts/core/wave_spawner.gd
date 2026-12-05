extends Node2D
class_name WaveSpawner

## Procedural wave spawner for Chromatic Drift.
## Escalates speed, pattern complexity, and shard placement with Global.level.

signal signal_wave_advanced(new_level: int)

const HAZARD_SCENE: PackedScene = preload("res://scenes/entities/hazard_bar.tscn")
const SHARD_SCENE: PackedScene = preload("res://scenes/entities/prism_shard.tscn")

const ARENA_WIDTH: float = 1080.0
const WAVE_DURATION: float = 14.0

var _spawn_timer: float = 0.8
var _shard_timer: float = 2.6
var _wave_timer: float = 0.0
var _pattern_index: int = 0


func reset_spawner() -> void:
	_spawn_timer = 0.75
	_shard_timer = 2.2
	_wave_timer = 0.0
	_pattern_index = 0
	for child in get_children():
		child.queue_free()


func _process(delta: float) -> void:
	if not Global.is_playing:
		return

	_wave_timer += delta
	if _wave_timer >= WAVE_DURATION:
		_wave_timer -= WAVE_DURATION
		Global.level += 1
		Global.signal_level_changed.emit(Global.level)
		Global.add_score(250)
		signal_wave_advanced.emit(Global.level)

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_next_pattern()
		var interval: float = maxf(1.55 - float(Global.level - 1) * 0.11, 0.62)
		_spawn_timer = interval

	_shard_timer -= delta
	if _shard_timer <= 0.0:
		_spawn_shard()
		_shard_timer = randf_range(2.2, 3.8)


func _spawn_next_pattern() -> void:
	var speed: float = 310.0 + float(Global.level - 1) * 38.0
	var roll: int = _pattern_index % 4
	_pattern_index += 1

	match roll:
		0:
			# 3-lane chromatic gate across the screen (always passable by matching color!)
			var channels: Array[int] = [Global.Channel.RED, Global.Channel.GREEN, Global.Channel.BLUE]
			channels.shuffle()
			var lane_w: float = 320.0
			for i in range(3):
				var x: float = 180.0 + float(i) * 360.0
				_spawn_hazard(channels[i], Vector2(x, -40.0), Vector2(0.0, speed), Vector2(lane_w, 34.0))
		1:
			# Staggered dual bars from top
			var ch1: int = randi() % 3
			var ch2: int = (ch1 + 1 + (randi() % 2)) % 3
			var left_x: float = randf_range(220.0, 400.0)
			var right_x: float = randf_range(680.0, 860.0)
			_spawn_hazard(ch1, Vector2(left_x, -40.0), Vector2(0.0, speed * 1.1), Vector2(340.0, 34.0))
			_spawn_hazard(ch2, Vector2(right_x, -180.0), Vector2(0.0, speed * 1.1), Vector2(340.0, 34.0))
		2:
			# Horizontal sweeper from left or right
			var from_left: bool = (randi() % 2) == 0
			var ch: int = randi() % 3
			var start_x: float = -160.0 if from_left else ARENA_WIDTH + 160.0
			var vx: float = speed * 0.95 if from_left else -speed * 0.95
			var y: float = randf_range(420.0, 1450.0)
			_spawn_hazard(ch, Vector2(start_x, y), Vector2(vx, 65.0), Vector2(220.0, 32.0))
		3:
			# Wide single barrier requiring a channel match or edge dodge
			var ch: int = randi() % 3
			var x: float = randf_range(340.0, 740.0)
			_spawn_hazard(ch, Vector2(x, -40.0), Vector2(0.0, speed * 1.05), Vector2(540.0, 36.0))


func _spawn_hazard(p_channel: int, p_pos: Vector2, p_vel: Vector2, p_size: Vector2) -> void:
	var hazard := HAZARD_SCENE.instantiate() as HazardBar
	add_child(hazard)
	hazard.add_to_group("hazard")
	hazard.setup(p_channel, p_pos, p_vel, p_size)


func _spawn_shard() -> void:
	var shard := SHARD_SCENE.instantiate() as PrismShard
	add_child(shard)
	shard.add_to_group("shard")
	var x: float = randf_range(120.0, ARENA_WIDTH - 120.0)
	var speed: float = 250.0 + float(Global.level - 1) * 20.0
	shard.setup(Vector2(x, -40.0), Vector2(0.0, speed))
