extends Node

## Global state management, channel definitions, signals, meta persistence,
## settings, combo timer (step-down decay), fever meter, magnet & chain timers.
## [TRACE: ARCHITECTURE.md]

signal signal_score_changed(new_score: int)
signal signal_high_score_changed(new_high_score: int)
signal signal_level_changed(new_level: int)
signal signal_hp_changed(new_hp: int, max_hp: int)
signal signal_channel_changed(new_channel: int)
signal signal_combo_changed(new_combo: int)
signal signal_game_over(final_score: int, is_new_best: bool)
signal signal_combo_expired
signal signal_fever_changed(active: bool)
signal signal_magnet_changed(active: bool)

enum Channel {
	RED = 0,
	GREEN = 1,
	BLUE = 2,
}

const SAVE_PATH: String = "user://save_data.cfg"
const MAX_HP: int = 3
const COMBO_WINDOW: float = 4.5
const COMBO_STEP_TIME: float = 0.85
const FEVER_DURATION: float = 5.0
const MAGNET_DURATION: float = 8.0
const MAX_COMBO: int = 8
const CHAIN_LENGTH: int = 5
const CHAIN_WINDOW: float = 1.8

const CHANNEL_COLORS: Dictionary = {
	Channel.RED: Color(1.0, 0.18, 0.42, 1.0),    # Neon Crimson
	Channel.GREEN: Color(0.05, 0.98, 0.62, 1.0), # Neon Mint
	Channel.BLUE: Color(0.08, 0.78, 1.0, 1.0),   # Neon Cyan
}

const CHANNEL_NAMES: Dictionary = {
	Channel.RED: "RED",
	Channel.GREEN: "GREEN",
	Channel.BLUE: "BLUE",
}

const CHANNEL_SHAPES: Dictionary = {
	Channel.RED: "TRIANGLE",
	Channel.GREEN: "DIAMOND",
	Channel.BLUE: "CIRCLE",
}

const CHANNEL_TAGS: Dictionary = {
	Channel.RED: "R",
	Channel.GREEN: "G",
	Channel.BLUE: "B",
}

# --- Run state ---------------------------------------------------------------
var score: int = 0
var high_score: int = 0
var best_wave: int = 0
var level: int = 1
var hp: int = MAX_HP
var combo: int = 1
var active_channel: int = Channel.RED
var is_playing: bool = false
var is_paused: bool = false

var combo_time_left: float = 0.0
var fever_meter: float = 0.0
var fever_active: bool = false
var fever_time_left: float = 0.0
var magnet_time_left: float = 0.0

var run_grazes: int = 0
var run_shards: int = 0
var run_time: float = 0.0
var run_max_combo: int = 1
var current_run_is_daily: bool = false
var current_run_date: String = ""

var _chain_id: int = -1
var _chain_count: int = 0
var _chain_timer: float = 0.0

# --- Persistent meta ---------------------------------------------------------
var total_runs: int = 0
var total_grazes: int = 0
var total_shards: int = 0
var total_time_sec: int = 0
var daily_runs: int = 0
var best_daily_score: int = 0
var last_daily_date: String = ""
var seen_onboarding: bool = false

# --- Settings (persisted) ----------------------------------------------------
var vibrate_on: bool = true
var shake_on: bool = true
var sound_on: bool = true
var reduced_flash: bool = false
var shader_on: bool = true
var music_on: bool = true


func _ready() -> void:
	load_progress()


func _process(delta: float) -> void:
	if not is_playing or is_paused:
		return

	run_time += delta

	if combo > 1:
		combo_time_left -= delta
		if combo_time_left <= 0.0:
			# Forgiving step-down: lose one combo level, brief grace to rebuild.
			combo -= 1
			signal_combo_changed.emit(combo)
			if combo > 1:
				combo_time_left = COMBO_STEP_TIME
			else:
				combo_time_left = 0.0
				signal_combo_expired.emit()

	if _chain_count > 0:
		_chain_timer -= delta
		if _chain_timer <= 0.0:
			_chain_count = 0
			_chain_id = -1

	if fever_active:
		fever_time_left -= delta
		if fever_time_left <= 0.0:
			fever_time_left = 0.0
			fever_active = false
			fever_meter = 0.0
			signal_fever_changed.emit(false)
	else:
		fever_meter = maxf(fever_meter - delta * 7.0, 0.0)

	if magnet_time_left > 0.0:
		magnet_time_left = maxf(magnet_time_left - delta, 0.0)
		if magnet_time_left <= 0.0:
			signal_magnet_changed.emit(false)


func reset_game() -> void:
	score = 0
	level = 1
	hp = MAX_HP
	combo = 1
	active_channel = Channel.RED
	is_playing = true
	is_paused = false
	combo_time_left = 0.0
	fever_meter = 0.0
	fever_active = false
	fever_time_left = 0.0
	magnet_time_left = 0.0
	_chain_id = -1
	_chain_count = 0
	_chain_timer = 0.0
	run_grazes = 0
	run_shards = 0
	run_time = 0.0
	run_max_combo = 1
	total_runs += 1
	save_progress()
	signal_score_changed.emit(score)
	signal_level_changed.emit(level)
	signal_hp_changed.emit(hp, MAX_HP)
	signal_combo_changed.emit(combo)
	signal_channel_changed.emit(active_channel)
	signal_fever_changed.emit(false)
	signal_magnet_changed.emit(false)


func get_score_mult() -> int:
	if fever_active:
		return mini(combo * 2, 10)
	return combo


func _check_best() -> void:
	if score > high_score:
		high_score = score
		signal_high_score_changed.emit(high_score)


func add_score(points: int) -> void:
	if not is_playing or is_paused:
		return
	score += points * get_score_mult()
	signal_score_changed.emit(score)
	_check_best()


func add_flat_score(points: int) -> void:
	if not is_playing or is_paused:
		return
	score += points
	signal_score_changed.emit(score)
	_check_best()


func increment_combo() -> void:
	combo = mini(combo + 1, MAX_COMBO)
	run_max_combo = maxi(run_max_combo, combo)
	combo_time_left = COMBO_WINDOW
	signal_combo_changed.emit(combo)


func refresh_combo_timer() -> void:
	combo_time_left = COMBO_WINDOW


func reset_combo() -> void:
	if combo != 1:
		combo = 1
		combo_time_left = 0.0
		signal_combo_changed.emit(combo)


func add_fever(amount: float) -> void:
	if fever_active:
		fever_time_left = minf(fever_time_left + amount * 0.015, FEVER_DURATION)
		return
	fever_meter = minf(fever_meter + amount, 100.0)
	if fever_meter >= 100.0:
		fever_active = true
		fever_time_left = FEVER_DURATION
		signal_fever_changed.emit(true)


func activate_magnet(duration: float = MAGNET_DURATION) -> void:
	magnet_time_left = duration
	signal_magnet_changed.emit(true)


func register_chain_shard(chain_id: int) -> bool:
	if magnet_time_left > 0.0:
		_chain_count = 0
		_chain_id = -1
		return false
	if chain_id != _chain_id:
		_chain_id = chain_id
		_chain_count = 1
		_chain_timer = CHAIN_WINDOW
		return false
	_chain_count += 1
	_chain_timer = CHAIN_WINDOW
	if _chain_count >= CHAIN_LENGTH:
		_chain_count = 0
		_chain_id = -1
		return true
	return false


func record_graze() -> void:
	run_grazes += 1
	total_grazes += 1


func record_shard() -> void:
	run_shards += 1
	total_shards += 1


func cycle_channel() -> int:
	active_channel = (active_channel + 1) % 3
	signal_channel_changed.emit(active_channel)
	trigger_haptic(18)
	return active_channel


func set_channel(channel: int, silent: bool = false) -> void:
	var clamped: int = posmod(channel, 3)
	if clamped != active_channel:
		active_channel = clamped
		signal_channel_changed.emit(active_channel)
		if not silent:
			trigger_haptic(18)


func heal(amount: int = 1) -> bool:
	if hp >= MAX_HP:
		return false
	hp = mini(hp + amount, MAX_HP)
	signal_hp_changed.emit(hp, MAX_HP)
	return true


func apply_damage(amount: int = 1) -> void:
	if not is_playing or is_paused:
		return
	hp = maxi(hp - amount, 0)
	reset_combo()
	if fever_active:
		fever_active = false
		fever_time_left = 0.0
		signal_fever_changed.emit(false)
	fever_meter = maxf(fever_meter - 45.0, 0.0)
	signal_hp_changed.emit(hp, MAX_HP)
	trigger_haptic(65)
	if hp <= 0:
		end_game()


func end_game() -> void:
	if not is_playing:
		return
	is_playing = false
	is_paused = false
	var previous_best: int = _read_saved_high_score()
	var is_new_best: bool = score > previous_best
	if score > high_score:
		high_score = score
	best_wave = maxi(best_wave, level)
	total_time_sec += int(run_time)
	if current_run_is_daily:
		daily_runs += 1
		last_daily_date = current_run_date
		best_daily_score = maxi(best_daily_score, score)
		current_run_is_daily = false
	save_progress()
	signal_game_over.emit(score, is_new_best)


func abandon_run() -> void:
	is_playing = false
	is_paused = false
	current_run_is_daily = false
	high_score = _read_saved_high_score()
	signal_high_score_changed.emit(high_score)


func get_channel_color(channel: int) -> Color:
	return CHANNEL_COLORS.get(channel, Color.WHITE)


func get_channel_name(channel: int) -> String:
	return CHANNEL_NAMES.get(channel, "UNKNOWN")


func get_channel_shape(channel: int) -> String:
	return CHANNEL_SHAPES.get(channel, "?")


func get_channel_tag(channel: int) -> String:
	return CHANNEL_TAGS.get(channel, "?")


func get_next_channel(channel: int) -> int:
	return (channel + 1) % 3


func trigger_haptic(duration_ms: int = 25) -> void:
	if not vibrate_on:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


# --- Persistence -------------------------------------------------------------

func save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "high_score", high_score)
	config.set_value("progress", "best_wave", best_wave)
	config.set_value("progress", "total_runs", total_runs)
	config.set_value("progress", "total_grazes", total_grazes)
	config.set_value("progress", "total_shards", total_shards)
	config.set_value("progress", "total_time_sec", total_time_sec)
	config.set_value("progress", "daily_runs", daily_runs)
	config.set_value("progress", "best_daily_score", best_daily_score)
	config.set_value("progress", "last_daily_date", last_daily_date)
	config.set_value("progress", "seen_onboarding", seen_onboarding)
	config.set_value("settings", "vibrate", vibrate_on)
	config.set_value("settings", "shake", shake_on)
	config.set_value("settings", "sound", sound_on)
	config.set_value("settings", "reduced_flash", reduced_flash)
	config.set_value("settings", "shader", shader_on)
	config.set_value("settings", "music", music_on)
	config.save(SAVE_PATH)


func load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		high_score = int(config.get_value("progress", "high_score", 0))
		best_wave = int(config.get_value("progress", "best_wave", 0))
		total_runs = int(config.get_value("progress", "total_runs", 0))
		total_grazes = int(config.get_value("progress", "total_grazes", 0))
		total_shards = int(config.get_value("progress", "total_shards", 0))
		total_time_sec = int(config.get_value("progress", "total_time_sec", 0))
		daily_runs = int(config.get_value("progress", "daily_runs", 0))
		best_daily_score = int(config.get_value("progress", "best_daily_score", 0))
		last_daily_date = String(config.get_value("progress", "last_daily_date", ""))
		seen_onboarding = bool(config.get_value("progress", "seen_onboarding", false))
		vibrate_on = bool(config.get_value("settings", "vibrate", true))
		shake_on = bool(config.get_value("settings", "shake", true))
		sound_on = bool(config.get_value("settings", "sound", true))
		reduced_flash = bool(config.get_value("settings", "reduced_flash", false))
		shader_on = bool(config.get_value("settings", "shader", true))
		music_on = bool(config.get_value("settings", "music", true))
	signal_high_score_changed.emit(high_score)


func reset_stats() -> void:
	high_score = 0
	best_wave = 0
	total_runs = 0
	total_grazes = 0
	total_shards = 0
	total_time_sec = 0
	daily_runs = 0
	best_daily_score = 0
	last_daily_date = ""
	save_progress()
	signal_high_score_changed.emit(high_score)


# Backwards-compatible wrappers (older call sites).
func save_high_score() -> void:
	save_progress()


func load_high_score() -> void:
	load_progress()


func _read_saved_high_score() -> int:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		return int(config.get_value("progress", "high_score", 0))
	return 0
