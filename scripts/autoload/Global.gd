extends Node

## Global state management, channel definitions, signals, and persistence.
## [TRACE: ARCHITECTURE.md]

signal signal_score_changed(new_score: int)
signal signal_high_score_changed(new_high_score: int)
signal signal_level_changed(new_level: int)
signal signal_hp_changed(new_hp: int, max_hp: int)
signal signal_channel_changed(new_channel: int)
signal signal_combo_changed(new_combo: int)
signal signal_game_over(final_score: int, is_new_best: bool)

enum Channel {
	RED = 0,
	GREEN = 1,
	BLUE = 2,
}

const SAVE_PATH: String = "user://save_data.cfg"
const MAX_HP: int = 3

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

const CHANNEL_TAGS: Dictionary = {
	Channel.RED: "R",
	Channel.GREEN: "G",
	Channel.BLUE: "B",
}

var score: int = 0
var high_score: int = 0
var level: int = 1
var hp: int = MAX_HP
var combo: int = 1
var active_channel: int = Channel.RED
var is_playing: bool = false


func _ready() -> void:
	load_high_score()


func reset_game() -> void:
	score = 0
	level = 1
	hp = MAX_HP
	combo = 1
	active_channel = Channel.RED
	is_playing = true
	signal_score_changed.emit(score)
	signal_level_changed.emit(level)
	signal_hp_changed.emit(hp, MAX_HP)
	signal_combo_changed.emit(combo)
	signal_channel_changed.emit(active_channel)


func add_score(points: int) -> void:
	if not is_playing:
		return
	score += points * combo
	signal_score_changed.emit(score)
	if score > high_score:
		high_score = score
		signal_high_score_changed.emit(high_score)


func increment_combo() -> void:
	combo = mini(combo + 1, 8)
	signal_combo_changed.emit(combo)


func reset_combo() -> void:
	if combo != 1:
		combo = 1
		signal_combo_changed.emit(combo)


func cycle_channel() -> int:
	active_channel = (active_channel + 1) % 3
	signal_channel_changed.emit(active_channel)
	trigger_haptic(18)
	return active_channel


func set_channel(channel: int) -> void:
	var clamped: int = posmod(channel, 3)
	if clamped != active_channel:
		active_channel = clamped
		signal_channel_changed.emit(active_channel)
		trigger_haptic(18)


func apply_damage(amount: int = 1) -> void:
	if not is_playing:
		return
	hp = maxi(hp - amount, 0)
	reset_combo()
	signal_hp_changed.emit(hp, MAX_HP)
	trigger_haptic(65)
	if hp <= 0:
		end_game()


func end_game() -> void:
	if not is_playing:
		return
	is_playing = false
	var previous_best: int = _read_saved_high_score()
	var is_new_best: bool = score > previous_best
	if score > high_score:
		high_score = score
	save_high_score()
	signal_game_over.emit(score, is_new_best)


func get_channel_color(channel: int) -> Color:
	return CHANNEL_COLORS.get(channel, Color.WHITE)


func get_channel_name(channel: int) -> String:
	return CHANNEL_NAMES.get(channel, "UNKNOWN")


func get_channel_tag(channel: int) -> String:
	return CHANNEL_TAGS.get(channel, "?")


func trigger_haptic(duration_ms: int = 25) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(duration_ms)


func save_high_score() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "high_score", high_score)
	config.save(SAVE_PATH)


func load_high_score() -> void:
	high_score = _read_saved_high_score()
	signal_high_score_changed.emit(high_score)


func _read_saved_high_score() -> int:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		return int(config.get_value("progress", "high_score", 0))
	return 0
