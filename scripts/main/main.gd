extends Control

## Central entry point for Chromatic Drift MVP.
## [TRACE: ARCHITECTURE.md]

@onready var backdrop: ArenaBackdrop = $ArenaBackdrop
@onready var spawner: WaveSpawner = $WaveSpawner
@onready var player: PlayerCore = $PlayerCore
@onready var shader_rect: ColorRect = $PostProcessLayer/ChromaticDriftRect

@onready var score_label: Label = $UILayer/HUD/TopBar/ScoreBox/ScoreLabel
@onready var best_label: Label = $UILayer/HUD/TopBar/ScoreBox/BestLabel
@onready var wave_label: Label = $UILayer/HUD/TopBar/WaveBox/WaveLabel
@onready var combo_label: Label = $UILayer/HUD/TopBar/WaveBox/ComboLabel
@onready var hp_label: Label = $UILayer/HUD/TopBar/HPBox/HPLabel
@onready var channel_button: Button = $UILayer/HUD/ChannelButton
@onready var toast_label: Label = $UILayer/HUD/ToastLabel

@onready var title_overlay: PanelContainer = $UILayer/TitleOverlay
@onready var title_best_label: Label = $UILayer/TitleOverlay/Margin/VBox/TitleBestLabel
@onready var start_button: Button = $UILayer/TitleOverlay/Margin/VBox/StartButton

@onready var game_over_overlay: PanelContainer = $UILayer/GameOverOverlay
@onready var final_score_label: Label = $UILayer/GameOverOverlay/Margin/VBox/FinalScoreLabel
@onready var final_best_label: Label = $UILayer/GameOverOverlay/Margin/VBox/FinalBestLabel
@onready var new_best_label: Label = $UILayer/GameOverOverlay/Margin/VBox/NewBestLabel
@onready var retry_button: Button = $UILayer/GameOverOverlay/Margin/VBox/RetryButton

var _drift_pulse: float = 0.0
var _flash_amount: float = 0.0
var _toast_tween: Tween = null


func _ready() -> void:
	print("Chromatic Drift MVP initialized")
	Global.signal_score_changed.connect(_on_score_changed)
	Global.signal_high_score_changed.connect(_on_high_score_changed)
	Global.signal_level_changed.connect(_on_level_changed)
	Global.signal_hp_changed.connect(_on_hp_changed)
	Global.signal_channel_changed.connect(_on_channel_changed)
	Global.signal_combo_changed.connect(_on_combo_changed)
	Global.signal_game_over.connect(_on_game_over)

	player.signal_phase_shifted.connect(_on_player_phase_shifted)
	player.signal_damaged.connect(_on_player_damaged)
	player.signal_grazed.connect(_on_player_grazed)
	player.signal_shard_collected.connect(_on_shard_collected)
	spawner.signal_wave_advanced.connect(_on_wave_advanced)

	start_button.pressed.connect(_start_game)
	retry_button.pressed.connect(_start_game)
	channel_button.pressed.connect(_on_channel_button_pressed)

	_show_title_screen()


func _process(delta: float) -> void:
	_drift_pulse = maxf(_drift_pulse - delta * 26.0, 0.0)
	_flash_amount = maxf(_flash_amount - delta * 4.5, 0.0)

	var mat := shader_rect.material as ShaderMaterial
	if mat:
		var base_drift: float = 2.5 + float(Global.level - 1) * 0.9
		mat.set_shader_parameter("drift_strength", minf(base_drift + _drift_pulse, 28.0))
		mat.set_shader_parameter("active_channel", Global.active_channel)
		mat.set_shader_parameter("flash_amount", _flash_amount)


func _show_title_screen() -> void:
	Global.is_playing = false
	title_overlay.visible = true
	game_over_overlay.visible = false
	channel_button.visible = false
	toast_label.modulate.a = 0.0
	title_best_label.text = "BEST: %d" % Global.high_score
	_refresh_hud()


func _start_game() -> void:
	title_overlay.visible = false
	game_over_overlay.visible = false
	channel_button.visible = true
	spawner.reset_spawner()
	player.reset_player()
	Global.reset_game()
	_drift_pulse = 8.0
	_show_toast("MATCH COLOR TO PHASE THROUGH", Global.get_channel_color(Global.active_channel))


func _refresh_hud() -> void:
	_on_score_changed(Global.score)
	_on_high_score_changed(Global.high_score)
	_on_level_changed(Global.level)
	_on_hp_changed(Global.hp, Global.MAX_HP)
	_on_combo_changed(Global.combo)
	_on_channel_changed(Global.active_channel)


func _on_score_changed(new_score: int) -> void:
	score_label.text = "SCORE %d" % new_score


func _on_high_score_changed(new_best: int) -> void:
	best_label.text = "BEST %d" % new_best


func _on_level_changed(new_level: int) -> void:
	wave_label.text = "WAVE %d" % new_level


func _on_combo_changed(new_combo: int) -> void:
	combo_label.text = "x%d COMBO" % new_combo
	combo_label.visible = new_combo > 1


func _on_hp_changed(new_hp: int, max_hp: int) -> void:
	var pips: String = ""
	for i in range(max_hp):
		pips += "◆ " if i < new_hp else "◇ "
	hp_label.text = pips.strip_edges()


func _on_channel_changed(new_channel: int) -> void:
	var col: Color = Global.get_channel_color(new_channel)
	var ch_name: String = Global.get_channel_name(new_channel)
	channel_button.text = "PHASE: %s" % ch_name
	channel_button.add_theme_color_override("font_color", col)


func _on_channel_button_pressed() -> void:
	if Global.is_playing:
		Global.cycle_channel()
		_drift_pulse = 12.0
		_flash_amount = 0.35


func _on_player_phase_shifted(_new_channel: int) -> void:
	_drift_pulse = 12.0
	_flash_amount = 0.35


func _on_player_damaged() -> void:
	backdrop.trigger_shake(22.0)
	_drift_pulse = 22.0
	_flash_amount = 0.9
	_show_toast("SIGNAL HIT!", Color(1.0, 0.25, 0.35, 1.0))


func _on_player_grazed(_world_pos: Vector2, channel: int) -> void:
	_drift_pulse = maxf(_drift_pulse, 6.0)
	_show_toast("PHASE GRAZE +%d" % (25 * Global.combo), Global.get_channel_color(channel))


func _on_shard_collected(_world_pos: Vector2) -> void:
	_show_toast("PRISM +%d" % (100 * Global.combo), Color(1.0, 0.95, 0.55, 1.0))


func _on_wave_advanced(new_level: int) -> void:
	_drift_pulse = 16.0
	_show_toast("WAVE %d" % new_level, Global.get_channel_color(Global.active_channel))


func _on_game_over(final_score: int, is_new_best: bool) -> void:
	channel_button.visible = false
	game_over_overlay.visible = true
	final_score_label.text = "SCORE: %d  •  WAVE %d" % [final_score, Global.level]
	final_best_label.text = "BEST: %d" % Global.high_score
	new_best_label.visible = is_new_best


func _show_toast(message: String, col: Color) -> void:
	toast_label.text = message
	toast_label.add_theme_color_override("font_color", col)
	toast_label.modulate.a = 1.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(0.45)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.45)
