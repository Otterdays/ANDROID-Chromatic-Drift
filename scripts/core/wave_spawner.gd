extends Node2D
class_name WaveSpawner

## Procedural wave spawner for Chromatic Drift.
## Scripted opener teaches chain -> graze gate -> dodge. Then weighted,
## no-repeat patterns unlock by wave, shard chains reward risky lines,
## powerup drops rotate, and every 5th wave triggers a Chroma Gate boss:
## 3 sequential triple-lane gates (one lane always matches your channel).

signal signal_wave_advanced(new_level: int)
signal signal_gate_started(tier: int)
signal signal_gate_cleared

const HAZARD_SCENE: PackedScene = preload("res://scenes/entities/hazard_bar.tscn")
const SHARD_SCENE: PackedScene = preload("res://scenes/entities/prism_shard.tscn")

const ARENA_WIDTH: float = 1080.0
const WAVE_DURATION: float = 12.0

var _spawn_timer: float = 0.8
var _shard_timer: float = 2.6
var _powerup_timer: float = 12.0
var _wave_timer: float = 0.0
var _last_roll: int = -1
var _opener_stage: int = 0
var _opener_timer: float = 0.0
var _boss_active: bool = false
var _gates_left: int = 0
var _boss_timer: float = 0.0
var _chain_seq: int = 0


func reset_spawner() -> void:
	_spawn_timer = 0.9
	_shard_timer = 3.0
	_powerup_timer = 12.0
	_wave_timer = 0.0
	_last_roll = -1
	_opener_stage = 0
	_opener_timer = 0.0
	_boss_active = false
	_gates_left = 0
	_boss_timer = 0.0
	for child in get_children():
		child.queue_free()


func _speed() -> float:
	return minf(290.0 + float(Global.level - 1) * 22.0, 540.0)


func _interval() -> float:
	return maxf(1.45 - float(Global.level - 1) * 0.07, 0.85)


func _shard_speed() -> float:
	return minf(250.0 + float(Global.level - 1) * 20.0, 480.0)


func clear_hazards() -> int:
	var cleared: int = 0
	for child in get_children():
		if child.is_in_group("hazard"):
			child.queue_free()
			cleared += 1
	if cleared > 0:
		Global.add_flat_score(cleared * 25)
	return cleared


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if not Global.is_playing or Global.is_paused:
		return

	_wave_timer += delta
	if _wave_timer >= WAVE_DURATION:
		_wave_timer -= WAVE_DURATION
		Global.level += 1
		Global.signal_level_changed.emit(Global.level)
		Global.add_flat_score(250 + (Global.level - 1) * 50)
		signal_wave_advanced.emit(Global.level)
		if Global.level % 5 == 0 and not _boss_active:
			_start_boss()

	# --- Chroma Gate boss: normal spawning pauses ---
	if _boss_active:
		_boss_timer -= delta
		if _boss_timer <= 0.0 and _gates_left > 0:
			_spawn_gate()
			_gates_left -= 1
			if _gates_left <= 0:
				_boss_active = false
				Global.add_flat_score(1000 + mini(maxi(Global.level / 5, 1), 6) * 250)
				var cade: int = PrismShard.KIND_HEAL if Global.hp < Global.MAX_HP \
					else PrismShard.KIND_MAGNET
				_spawn_shard_at(Vector2(540.0, -60.0),
					Vector2(0.0, _shard_speed() * 0.9), cade)
				signal_gate_cleared.emit()
			else:
				var tier_now: int = maxi(Global.level / 5, 1)
				_boss_timer = clampf(2.6 - float(tier_now) * 0.15, 2.0, 2.6)
		return

	# --- Scripted opener (teach chain, graze gate, dodge) ---
	if _opener_stage < 3:
		_opener_timer += delta
		if _opener_stage == 0 and _opener_timer >= 1.0:
			_spawn_shard_chain(0, 540.0)
			_opener_stage = 1
		elif _opener_stage == 1 and _opener_timer >= 3.4:
			_spawn_triple_gate(_speed(), Global.active_channel)
			_opener_stage = 2
		elif _opener_stage == 2 and _opener_timer >= 6.4:
			var danger_ch: int = (Global.active_channel + 1) % 3
			_spawn_hazard(danger_ch, Vector2(540.0, -40.0),
				Vector2(0.0, _speed()), Vector2(540.0, 36.0))
			_opener_stage = 3
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_next_pattern()
		_spawn_timer = _interval()

	_shard_timer -= delta
	if _shard_timer <= 0.0:
		if randf() < 0.28:
			_spawn_shard_chain(-1, randf_range(220.0, 860.0))
		else:
			_spawn_shard()
		_shard_timer = randf_range(3.6, 5.2)

	_powerup_timer -= delta
	if _powerup_timer <= 0.0:
		_spawn_powerup()
		_powerup_timer = randf_range(18.0, 26.0)


func _start_boss() -> void:
	for child in get_children():
		if child.is_in_group("hazard"):
			child.queue_free()
	_boss_active = true
	_gates_left = 3
	_boss_timer = 1.6
	signal_gate_started.emit(maxi(Global.level / 5, 1))


func _spawn_gate() -> void:
	var tier: int = maxi(Global.level / 5, 1)
	var speed: float = minf(330.0 + float(tier) * 25.0, 480.0)
	var lane: int = _spawn_triple_gate(speed, Global.active_channel)
	var lane_x: float = 180.0 + float(lane) * 360.0
	_spawn_shard_at(Vector2(lane_x, -340.0), Vector2(0.0, speed * 0.95),
		PrismShard.KIND_NORMAL)


func _spawn_triple_gate(speed: float, guaranteed_channel: int = -1) -> int:
	var lanes: Array[int] = [0, 1, 2]
	var channels: Array[int] = []
	var guaranteed_lane: int = -1
	if guaranteed_channel >= 0:
		guaranteed_lane = randi() % 3
		var others: Array[int] = []
		for c in [Global.Channel.RED, Global.Channel.GREEN, Global.Channel.BLUE]:
			if int(c) != guaranteed_channel:
				others.append(int(c))
		others.shuffle()
		channels.resize(3)
		channels[guaranteed_lane] = guaranteed_channel
		var oi: int = 0
		for i in range(3):
			if i != guaranteed_lane:
				channels[i] = others[oi]
				oi += 1
	else:
		channels = [Global.Channel.RED, Global.Channel.GREEN, Global.Channel.BLUE]
		channels.shuffle()
	for i in range(3):
		var x: float = 180.0 + float(i) * 360.0
		_spawn_hazard(channels[i], Vector2(x, -40.0), Vector2(0.0, speed),
			Vector2(260.0, 34.0))
	return guaranteed_lane


func _pattern_pool() -> Array[int]:
	var pool: Array[int] = [0, 1, 2, 3]
	if Global.level >= 2:
		pool.append(4)
	if Global.level >= 3:
		pool.append(5)
		pool.append(6)
	if Global.level >= 4:
		pool.append(7)
	if Global.level >= 6:
		pool.append(8)
	return pool


func _pick_roll() -> int:
	var pool: Array[int] = _pattern_pool()
	if pool.size() <= 1:
		return pool[0]
	var roll: int = pool[randi() % pool.size()]
	while roll == _last_roll:
		roll = pool[randi() % pool.size()]
	_last_roll = roll
	return roll


func _spawn_next_pattern() -> void:
	var speed: float = _speed()
	var roll: int = _pick_roll()

	match roll:
		0:
			_spawn_triple_gate(speed)
		1:
			var ch1: int = randi() % 3
			var ch2: int = (ch1 + 1 + (randi() % 2)) % 3
			var left_x: float = randf_range(300.0, 400.0)
			var right_x: float = randf_range(680.0, 780.0)
			var k2: int = 1 if Global.level >= 4 and randf() < 0.4 else 0
			_spawn_hazard(ch1, Vector2(left_x, -40.0), Vector2(0.0, speed * 1.05),
				Vector2(340.0, 34.0))
			_spawn_hazard(ch2, Vector2(right_x, -180.0), Vector2(0.0, speed * 1.05),
				Vector2(340.0, 34.0), k2)
		2:
			if Global.level >= 3 and randf() < 0.5:
				# Pincer sweep: opposite edges converging.
				var ch_a: int = randi() % 3
				var ch_b: int = (ch_a + 1 + (randi() % 2)) % 3
				var py: float = randf_range(500.0, 1300.0)
				_spawn_hazard(ch_a, Vector2(-160.0, py - 120.0),
					Vector2(speed * 0.95, 55.0), Vector2(220.0, 32.0))
				_spawn_hazard(ch_b, Vector2(ARENA_WIDTH + 160.0, py + 120.0),
					Vector2(-speed * 0.95, -55.0), Vector2(220.0, 32.0))
			else:
				var from_left: bool = (randi() % 2) == 0
				var ch: int = randi() % 3
				var start_x: float = -160.0 if from_left else ARENA_WIDTH + 160.0
				var vx: float = speed * 0.95 if from_left else -speed * 0.95
				var y: float = randf_range(420.0, 1450.0)
				_spawn_hazard(ch, Vector2(start_x, y), Vector2(vx, 65.0),
					Vector2(220.0, 32.0))
		3:
			var ch: int = randi() % 3
			var x: float = randf_range(400.0, 680.0)
			var kk: int = 1 if Global.level >= 4 and randf() < 0.45 else 0
			_spawn_hazard(ch, Vector2(x, -40.0), Vector2(0.0, speed * 1.05),
				Vector2(540.0, 36.0), kk)
		4:
			# Zipper: alternating wide bars, sequential channels.
			var start_ch: int = randi() % 3
			for i in range(4):
				var zx: float = 260.0 if i % 2 == 0 else 820.0
				_spawn_hazard((start_ch + i) % 3, Vector2(zx, -40.0 - float(i) * 150.0),
					Vector2(0.0, speed), Vector2(380.0, 34.0))
		5:
			# Split-V: corridor opens down the center.
			var ch: int = randi() % 3
			_spawn_hazard(ch, Vector2(500.0, -40.0),
				Vector2(-speed * 0.45, speed * 0.9), Vector2(310.0, 32.0))
			_spawn_hazard(ch, Vector2(580.0, -40.0),
				Vector2(speed * 0.45, speed * 0.9), Vector2(310.0, 32.0))
		6:
			# Diagonal rain.
			var chs: Array[int] = [Global.Channel.RED, Global.Channel.GREEN, Global.Channel.BLUE]
			chs.shuffle()
			for i in range(3):
				var dx: float = 200.0 + float(i) * 340.0
				var dvx: float = float(i - 1) * 115.0
				_spawn_hazard(chs[i], Vector2(dx, -40.0),
					Vector2(dvx, speed * 1.05), Vector2(220.0, 32.0))
		7:
			# Drifter pair (wave 4+ sine weavers).
			var ch1: int = randi() % 3
			var ch2: int = (ch1 + 1 + (randi() % 2)) % 3
			_spawn_hazard(ch1, Vector2(randf_range(300.0, 420.0), -40.0),
				Vector2(0.0, speed), Vector2(300.0, 34.0), 1)
			_spawn_hazard(ch2, Vector2(randf_range(660.0, 780.0), -220.0),
				Vector2(0.0, speed), Vector2(300.0, 34.0), 1)
		8:
			# Rush hour (wave 6+): two quick reaction bars.
			var lanes: Array[int] = [0, 1, 2]
			lanes.shuffle()
			for i in range(2):
				var rx: float = 180.0 + float(lanes[i]) * 360.0
				_spawn_hazard(lanes[i] % 3, Vector2(rx, -40.0 - float(i) * 210.0),
					Vector2(0.0, speed * 1.18), Vector2(280.0, 34.0))


func _spawn_hazard(p_channel: int, p_pos: Vector2, p_vel: Vector2, p_size: Vector2,
		p_kind: int = 0) -> HazardBar:
	var hazard := HAZARD_SCENE.instantiate() as HazardBar
	add_child(hazard)
	hazard.add_to_group("hazard")
	hazard.setup(p_channel, p_pos, p_vel, p_size, p_kind)
	return hazard


func _spawn_shard_at(p_pos: Vector2, p_vel: Vector2, p_kind: int,
		p_chain_id: int = -1) -> void:
	var shard := SHARD_SCENE.instantiate() as PrismShard
	add_child(shard)
	shard.add_to_group("shard")
	shard.setup(p_pos, p_vel, p_kind, p_chain_id)


func _spawn_shard() -> void:
	var x: float = randf_range(120.0, ARENA_WIDTH - 120.0)
	var kind: int = PrismShard.KIND_NORMAL
	var roll: float = randf()
	if roll < 0.13 and Global.hp < Global.MAX_HP:
		kind = PrismShard.KIND_HEAL
	elif roll < 0.19:
		kind = PrismShard.KIND_MAGNET
	_spawn_shard_at(Vector2(x, -40.0), Vector2(0.0, _shard_speed()), kind)


func _spawn_shard_chain(formation: int, base_x: float) -> void:
	_chain_seq += 1
	var form: int = formation if formation >= 0 else randi() % 3
	var speed: float = _shard_speed()
	for i in range(5):
		var px: float = base_x
		if form == 1:
			px = base_x + float(i - 2) * 72.0
		elif form == 2:
			px = base_x + sin(float(i) * 1.15) * 125.0
		px = clampf(px, 90.0, ARENA_WIDTH - 90.0)
		_spawn_shard_at(Vector2(px, -40.0 - float(i) * 92.0),
			Vector2(0.0, speed), PrismShard.KIND_NORMAL, _chain_seq)


func _spawn_powerup() -> void:
	var kind: int = PrismShard.KIND_CHRONO
	var roll: float = randf()
	if roll < 0.35:
		kind = PrismShard.KIND_MAGNET
	elif roll < 0.65 or Global.level < 3:
		kind = PrismShard.KIND_CHRONO
	else:
		kind = PrismShard.KIND_NOVA
	var x: float = randf_range(160.0, ARENA_WIDTH - 160.0)
	_spawn_shard_at(Vector2(x, -40.0), Vector2(0.0, 235.0), kind)
