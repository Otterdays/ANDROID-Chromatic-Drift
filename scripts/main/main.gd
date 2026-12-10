extends Control

## Central entry point for Chromatic Drift.
## Screen flow: MENU (attract mode behind) -> PLAYING <-> PAUSED -> GAMEOVER,
## with HOW / SETTINGS / STATS pages that return to whichever screen opened them.

enum Screen { MENU, PLAYING, PAUSED, GAMEOVER }

const PAGE_NONE: int = 0
const PAGE_HOW: int = 1
const PAGE_SETTINGS: int = 2
const PAGE_STATS: int = 3

const COL_GOLD := Color(1.0, 0.82, 0.30)
const COL_SLATE := Color(0.55, 0.68, 0.95)
const COL_DANGER := Color(1.0, 0.32, 0.45)
const COL_PANEL_BG := Color(0.015, 0.025, 0.07, 0.86)
const MONTHS: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN",
	"JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

@onready var world: Node2D = $World
@onready var backdrop: ArenaBackdrop = $World/ArenaBackdrop
@onready var spawner: WaveSpawner = $World/WaveSpawner
@onready var player: PlayerCore = $World/PlayerCore
@onready var fx: FxLayer = $World/FxLayer
@onready var sfx: SfxBank = $SfxBank
@onready var shader_rect: ColorRect = $PostProcessLayer/ChromaticDriftRect

@onready var hud: Control = $UILayer/HUD
@onready var score_label: Label = $UILayer/HUD/TopBar/ScoreBox/ScoreLabel
@onready var best_label: Label = $UILayer/HUD/TopBar/ScoreBox/BestLabel
@onready var wave_label: Label = $UILayer/HUD/TopBar/WaveBox/WaveLabel
@onready var combo_label: Label = $UILayer/HUD/TopBar/WaveBox/ComboLabel
@onready var hp_label: Label = $UILayer/HUD/TopBar/HPBox/HPLabel
@onready var channel_label: Label = $UILayer/HUD/ChannelButton
@onready var toast_label: Label = $UILayer/HUD/ToastLabel

@onready var title_overlay: PanelContainer = $UILayer/TitleOverlay
@onready var title_best_label: Label = $UILayer/TitleOverlay/Margin/VBox/TitleBestLabel
@onready var start_button: Button = $UILayer/TitleOverlay/Margin/VBox/StartButton

@onready var game_over_overlay: PanelContainer = $UILayer/GameOverOverlay
@onready var final_score_label: Label = $UILayer/GameOverOverlay/Margin/VBox/FinalScoreLabel
@onready var final_best_label: Label = $UILayer/GameOverOverlay/Margin/VBox/FinalBestLabel
@onready var new_best_label: Label = $UILayer/GameOverOverlay/Margin/VBox/NewBestLabel
@onready var retry_button: Button = $UILayer/GameOverOverlay/Margin/VBox/RetryButton

var _screen: int = Screen.MENU
var _page_kind: int = PAGE_NONE
var _page_return: int = Screen.MENU
var _run_daily: bool = false

var _drift_pulse: float = 0.0
var _flash_amount: float = 0.0
var _flash_tint: Color = Color.WHITE
var _toast_tween: Tween = null
var _toast_lock_until: float = 0.0
var _elapsed: float = 0.0
var _trauma: float = 0.0
var _time_token: int = 0
var _danger_smooth: float = 0.0
var _fever_smooth: float = 0.0
var _speed_lines_val: float = 0.0
var _active_color_smooth: Color = Color(1.0, 0.18, 0.42)
var _survival_acc: float = 0.0
var _graze_pitch: float = 1.0
var _attract_t: float = 0.0
var _attract_spawn_t: float = 0.4
var _menu_channel_t: float = 0.0

var _score_pop_tween: Tween = null
var _banner_scale_tween: Tween = null
var _banner_fade_tween: Tween = null
var _screen_tween: Tween = null

var _channel_style: StyleBoxFlat = null
var music: MusicBank = null
var _fever_bar_bg: ColorRect = null
var _fever_bar_fg: ColorRect = null
var _restart_button: Button = null
var _resume_button: Button = null
var _restart_armed: bool = false
var _restart_arm_t: float = 0.0
var _toggle_by_key: Dictionary = {}

# Code-built UI
var _pause_button: Button = null
var _wave_banner: Label = null
var _fever_label: Label = null
var _ob_label: Label = null
var _ob_skip_button: Button = null
var _daily_button: Button = null
var _copy_button: Button = null
var _pause_overlay: PanelContainer = null
var _pause_score_label: Label = null
var _how_overlay: PanelContainer = null
var _settings_overlay: PanelContainer = null
var _stats_overlay: PanelContainer = null
var _stats_labels: Array[Label] = []
var _reset_button: Button = null
var _reset_armed: bool = false
var _reset_arm_t: float = 0.0

# Onboarding (first run only)
var _ob_step: int = -1
var _ob_timer: float = 0.0
var _ob_start_pos: Vector2 = Vector2.ZERO
var _ob_phased: bool = false
var _ob_grazed: bool = false


func _ready() -> void:
	print("Chromatic Drift initialized")
	Global.signal_score_changed.connect(_on_score_changed)
	Global.signal_high_score_changed.connect(_on_high_score_changed)
	Global.signal_level_changed.connect(_on_level_changed)
	Global.signal_hp_changed.connect(_on_hp_changed)
	Global.signal_channel_changed.connect(_on_channel_changed)
	Global.signal_combo_changed.connect(_on_combo_changed)
	Global.signal_combo_expired.connect(_on_combo_expired)
	Global.signal_fever_changed.connect(_on_fever_changed)
	Global.signal_magnet_changed.connect(_on_magnet_changed)
	Global.signal_game_over.connect(_on_game_over)

	player.signal_phase_shifted.connect(_on_player_phase_shifted)
	player.signal_damaged.connect(_on_player_damaged)
	player.signal_grazed.connect(_on_player_grazed)
	player.signal_skimmed.connect(_on_player_skimmed)
	player.signal_shard_collected.connect(_on_shard_collected)
	player.signal_chain_completed.connect(_on_chain_completed)
	player.signal_powerup_collected.connect(_on_powerup_collected)
	spawner.signal_wave_advanced.connect(_on_wave_advanced)
	spawner.signal_gate_started.connect(_on_gate_started)
	spawner.signal_gate_cleared.connect(_on_gate_cleared)

	start_button.pressed.connect(_on_start_pressed)
	retry_button.pressed.connect(_on_retry_pressed)

	_channel_style = StyleBoxFlat.new()
	_channel_style.set_border_width_all(3)
	_channel_style.set_corner_radius_all(16)

	music = MusicBank.new()
	add_child(music)
	_build_code_ui()
	($UILayer/GameOverOverlay/Margin/VBox as VBoxContainer).move_child(new_best_label, 2)
	_style_existing_ui()
	_active_color_smooth = Global.get_channel_color(Global.active_channel)
	_refresh_hud()
	_show_menu()


# --------------------------------------------------------------------------
# Code-built UI: pause button, banner, menu buttons, pages
# --------------------------------------------------------------------------

func _neon_box(bg: Color, border: Color, bw: int = 3, radius: int = 22) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 28.0
	s.content_margin_right = 28.0
	s.content_margin_top = 10.0
	s.content_margin_bottom = 10.0
	return s


func _style_button(b: Button, accent: Color, font_size: int, primary: bool = false) -> void:
	var bg: Color = accent.darkened(0.55) if primary else Color(0.04, 0.06, 0.14, 0.96)
	b.add_theme_stylebox_override("normal", _neon_box(bg, accent.darkened(0.2)))
	b.add_theme_stylebox_override("hover", _neon_box(bg.lightened(0.15), accent, 4))
	b.add_theme_stylebox_override("pressed", _neon_box(accent.darkened(0.35), accent))
	b.add_theme_stylebox_override("disabled",
		_neon_box(Color(0.03, 0.03, 0.05, 0.7), Color(0.3, 0.3, 0.35, 0.6)))
	var focus := _neon_box(Color(0, 0, 0, 0), Color.WHITE, 5)
	focus.draw_center = false
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)


func _style_panel(p: PanelContainer, accent: Color) -> void:
	p.add_theme_stylebox_override("panel", _neon_box(COL_PANEL_BG, accent, 3, 30))


func _make_label(parent: Node, text: String, font_size: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	parent.add_child(lbl)
	return lbl


func _make_button(parent: Node, text: String, min_h: float, font_size: int,
		accent: Color, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0.0, min_h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	_style_button(b, accent, font_size, primary)
	return b


func _make_overlay(title_text: String, accent: Color) -> Array:
	var ui_layer: CanvasLayer = $UILayer
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -440.0
	panel.offset_top = -540.0
	panel.offset_right = 440.0
	panel.offset_bottom = 540.0
	panel.visible = false
	ui_layer.add_child(panel)
	_style_panel(panel, accent)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_bottom", 36)
	panel.add_child(margin)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	margin.add_child(vbox)
	_make_label(vbox, title_text, 52, Color.WHITE)
	return [panel, vbox]


func _make_toggle(parent: Node, text: String, key: String, initial: bool) -> CheckButton:
	var cb := CheckButton.new()
	cb.text = text
	cb.button_pressed = initial
	cb.custom_minimum_size = Vector2(0.0, 84.0)
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(cb)
	_style_button(cb, COL_GOLD, 32)
	cb.set_meta("base_label", text)
	cb.text = "%s: %s" % [text, "ON" if initial else "OFF"]
	_toggle_by_key[key] = cb
	cb.toggled.connect(_on_setting_toggled.bind(key))
	return cb


func _build_code_ui() -> void:
	# Pause button (HUD, below the top bar)
	_pause_button = Button.new()
	_pause_button.text = "PAUSE"
	_pause_button.anchor_left = 1.0
	_pause_button.anchor_right = 1.0
	_pause_button.offset_left = -276.0
	_pause_button.offset_top = 160.0
	_pause_button.offset_right = -24.0
	_pause_button.offset_bottom = 272.0
	hud.add_child(_pause_button)
	_style_button(_pause_button, COL_SLATE, 30)
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.pressed.connect(_on_pause_button_pressed)

	# Wave banner
	_wave_banner = Label.new()
	_wave_banner.anchor_left = 0.0
	_wave_banner.anchor_right = 1.0
	_wave_banner.anchor_top = 0.30
	_wave_banner.anchor_bottom = 0.30
	_wave_banner.offset_top = -80.0
	_wave_banner.offset_bottom = 80.0
	_wave_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner.add_theme_font_size_override("font_size", 84)
	_wave_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner.modulate.a = 0.0
	_wave_banner.visible = false
	hud.add_child(_wave_banner)

	# Fever indicator
	_fever_label = Label.new()
	_fever_label.text = "FEVER x2!"
	_fever_label.anchor_left = 0.5
	_fever_label.anchor_right = 0.5
	_fever_label.offset_left = -240.0
	_fever_label.offset_top = 236.0
	_fever_label.offset_right = 240.0
	_fever_label.offset_bottom = 292.0
	_fever_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fever_label.add_theme_font_size_override("font_size", 32)
	_fever_label.add_theme_color_override("font_color", COL_GOLD)
	_fever_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fever_label.visible = false
	hud.add_child(_fever_label)

	# Fever meter bar (fills toward FEVER, drains on decay)
	_fever_bar_bg = ColorRect.new()
	_fever_bar_bg.anchor_left = 0.5
	_fever_bar_bg.anchor_right = 0.5
	_fever_bar_bg.offset_left = -170.0
	_fever_bar_bg.offset_top = 296.0
	_fever_bar_bg.offset_right = 170.0
	_fever_bar_bg.offset_bottom = 308.0
	_fever_bar_bg.color = Color(0.05, 0.06, 0.12, 0.85)
	_fever_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fever_bar_bg.visible = false
	hud.add_child(_fever_bar_bg)
	_fever_bar_fg = ColorRect.new()
	_fever_bar_fg.anchor_left = 0.5
	_fever_bar_fg.anchor_right = 0.5
	_fever_bar_fg.offset_left = -166.0
	_fever_bar_fg.offset_top = 298.5
	_fever_bar_fg.offset_right = 166.0
	_fever_bar_fg.offset_bottom = 305.5
	_fever_bar_fg.color = COL_GOLD
	_fever_bar_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fever_bar_fg.visible = false
	hud.add_child(_fever_bar_fg)

	# Onboarding hint + skip
	_ob_label = Label.new()
	_ob_label.anchor_left = 0.0
	_ob_label.anchor_right = 1.0
	_ob_label.anchor_top = 1.0
	_ob_label.anchor_bottom = 1.0
	_ob_label.offset_left = 90.0
	_ob_label.offset_top = -330.0
	_ob_label.offset_right = -285.0
	_ob_label.offset_bottom = -248.0
	_ob_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ob_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ob_label.add_theme_font_size_override("font_size", 28)
	_ob_label.add_theme_color_override("font_color", COL_GOLD)
	_ob_label.add_theme_stylebox_override("normal",
		_neon_box(Color(0.02, 0.03, 0.07, 0.82), COL_GOLD.darkened(0.3), 2, 16))
	_ob_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ob_label.visible = false
	hud.add_child(_ob_label)
	_ob_skip_button = Button.new()
	_ob_skip_button.text = "SKIP"
	_ob_skip_button.anchor_left = 1.0
	_ob_skip_button.anchor_right = 1.0
	_ob_skip_button.anchor_top = 1.0
	_ob_skip_button.anchor_bottom = 1.0
	_ob_skip_button.offset_left = -196.0
	_ob_skip_button.offset_top = -330.0
	_ob_skip_button.offset_right = -70.0
	_ob_skip_button.offset_bottom = -248.0
	hud.add_child(_ob_skip_button)
	_style_button(_ob_skip_button, COL_SLATE, 24)
	_ob_skip_button.focus_mode = Control.FOCUS_NONE
	_ob_skip_button.visible = false
	_ob_skip_button.pressed.connect(_finish_onboarding)

	# Extra menu buttons appended to the title panel
	var title_vbox: VBoxContainer = $UILayer/TitleOverlay/Margin/VBox
	_daily_button = _make_button(title_vbox, "DAILY", 84.0, 32, COL_GOLD)
	_daily_button.pressed.connect(_on_daily_pressed)
	var how_b := _make_button(title_vbox, "HOW TO PLAY", 84.0, 32, COL_SLATE)
	how_b.pressed.connect(_on_how_pressed)
	var set_b := _make_button(title_vbox, "SETTINGS", 84.0, 32, COL_SLATE)
	set_b.pressed.connect(_on_settings_pressed)
	var stats_b := _make_button(title_vbox, "STATS", 84.0, 32, COL_SLATE)
	stats_b.pressed.connect(_on_stats_pressed)

	# Extra game-over buttons
	var go_vbox: VBoxContainer = $UILayer/GameOverOverlay/Margin/VBox
	_copy_button = _make_button(go_vbox, "COPY SCORE", 84.0, 32, COL_SLATE)
	_copy_button.pressed.connect(_on_copy_score_pressed)
	var menu_b := _make_button(go_vbox, "MAIN MENU", 84.0, 32, COL_SLATE)
	menu_b.pressed.connect(_on_menu_pressed)

	# Pause overlay
	var pause_parts: Array = _make_overlay("PAUSED", COL_SLATE)
	_pause_overlay = pause_parts[0] as PanelContainer
	var pause_vbox: VBoxContainer = pause_parts[1] as VBoxContainer
	_pause_score_label = _make_label(pause_vbox, "", 32, COL_SLATE)
	_resume_button = _make_button(pause_vbox, "RESUME", 104.0, 42, COL_GOLD, true)
	_resume_button.pressed.connect(_on_resume_pressed)
	var pset_b := _make_button(pause_vbox, "SETTINGS", 88.0, 34, COL_SLATE)
	pset_b.pressed.connect(_on_settings_pressed)
	_restart_button = _make_button(pause_vbox, "RESTART", 88.0, 34, COL_DANGER)
	_restart_button.pressed.connect(_on_restart_pressed)
	var pmenu_b := _make_button(pause_vbox, "MAIN MENU (ABANDON RUN)", 88.0, 34, COL_DANGER)
	pmenu_b.pressed.connect(_on_quit_to_menu_pressed)
	_make_label(pause_vbox, "Leaving discards this run. It won't count toward your best.", 24,
		Color(0.82, 0.86, 0.98, 1.0))

	# How-to-play page
	var how_parts: Array = _make_overlay("HOW TO PLAY", COL_SLATE)
	_how_overlay = how_parts[0] as PanelContainer
	var how_vbox: VBoxContainer = how_parts[1] as VBoxContainer
	_make_label(how_vbox,
		"DRAG anywhere to steer (WASD/arrows on desktop).\n"
		+ "TAP, SPACE or right-click to shift: RED triangle -> GREEN diamond -> BLUE circle. A second-thumb tap also shifts.\n\n"
		+ "HOLLOW dashed bar + YOUR shape = safe. Fly through it: GRAZE.\n"
		+ "SOLID bar, white border = danger. Skim the edge: SKIM. Touch it: lose 1 shield.\n\n"
		+ "Diamond prisms build COMBO up to x8 - it ticks down if you stop collecting. Grazes, skims and prisms fill FEVER; at 100% your multiplier doubles (max x10) for 5s.\n\n"
		+ "Every 5th wave: CHROMA GATE - take the lane matching your shape, or tap-shift as it arrives.\n"
		+ "Pickups: + shield, magnet horseshoe, chrono clock (slow-mo), nova star (clears hazards).",
		28, Color(0.92, 0.94, 1.0, 0.95))
	var replay_b := _make_button(how_vbox, "REPLAY TUTORIAL", 84.0, 32, COL_SLATE)
	replay_b.pressed.connect(_on_replay_tutorial_pressed)
	var how_back := _make_button(how_vbox, "BACK", 92.0, 36, COL_GOLD, true)
	how_back.pressed.connect(_on_page_back_pressed)

	# Settings page
	var set_parts: Array = _make_overlay("SETTINGS", COL_SLATE)
	_settings_overlay = set_parts[0] as PanelContainer
	var set_vbox: VBoxContainer = set_parts[1] as VBoxContainer
	_make_toggle(set_vbox, "SOUND FX", "sound", Global.sound_on)
	_make_toggle(set_vbox, "MUSIC", "music", Global.music_on)
	_make_toggle(set_vbox, "VIBRATION", "vibrate", Global.vibrate_on)
	_make_toggle(set_vbox, "SCREEN SHAKE", "shake", Global.shake_on)
	_make_toggle(set_vbox, "REDUCED FLASHING", "reduced_flash", Global.reduced_flash)
	_make_toggle(set_vbox, "CHROMATIC EFFECTS", "shader", Global.shader_on)
	_make_label(set_vbox, "Changes save instantly. Effects off saves battery.",
		24, Color(0.75, 0.8, 0.95, 0.9))
	var set_back := _make_button(set_vbox, "BACK", 92.0, 36, COL_GOLD, true)
	set_back.pressed.connect(_on_page_back_pressed)

	# Stats page
	var stats_parts: Array = _make_overlay("STATS", COL_GOLD)
	_stats_overlay = stats_parts[0] as PanelContainer
	var stats_vbox: VBoxContainer = stats_parts[1] as VBoxContainer
	for i in range(7):
		_stats_labels.append(_make_label(stats_vbox, "-", 31, Color(0.92, 0.94, 1.0)))
		_stats_labels[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_make_label(stats_vbox, "Erases scores and totals. Settings stay.", 24, Color(0.75, 0.8, 0.95, 0.9))
	_reset_button = _make_button(stats_vbox, "RESET PROGRESS", 88.0, 32, COL_DANGER)
	_reset_button.pressed.connect(_on_reset_stats_pressed)
	var stats_back := _make_button(stats_vbox, "BACK", 92.0, 36, COL_GOLD, true)
	stats_back.pressed.connect(_on_page_back_pressed)


func _style_existing_ui() -> void:
	_style_panel(title_overlay, COL_GOLD)
	_style_panel(game_over_overlay, COL_DANGER)
	_style_button(start_button, COL_GOLD, 44, true)
	final_score_label.add_theme_font_size_override("font_size", 72)
	_style_button(retry_button, COL_GOLD, 44, true)


# --------------------------------------------------------------------------
# Screen flow
# --------------------------------------------------------------------------

func _hide_pages() -> void:
	if _reset_armed:
		_reset_armed = false
		if _reset_button:
			_reset_button.text = "RESET PROGRESS"
	if _how_overlay:
		_how_overlay.visible = false
	if _settings_overlay:
		_settings_overlay.visible = false
	if _stats_overlay:
		_stats_overlay.visible = false


func _show_screen(s: int) -> void:
	_screen = s
	_hide_pages()
	_page_kind = PAGE_NONE
	var in_game: bool = (s == Screen.PLAYING or s == Screen.PAUSED)
	hud.visible = in_game
	title_overlay.visible = (s == Screen.MENU)
	game_over_overlay.visible = (s == Screen.GAMEOVER)
	if _pause_overlay:
		_pause_overlay.visible = (s == Screen.PAUSED)
	if _pause_button:
		_pause_button.visible = (s == Screen.PLAYING)
	toast_label.modulate.a = 0.0


func _open_page(kind: int) -> void:
	_page_return = _screen
	_page_kind = kind
	_hide_pages()
	match kind:
		PAGE_HOW:
			_how_overlay.visible = true
		PAGE_SETTINGS:
			_settings_overlay.visible = true
		PAGE_STATS:
			_refresh_stats_labels()
			_stats_overlay.visible = true
	title_overlay.visible = false
	game_over_overlay.visible = false
	if _pause_overlay:
		_pause_overlay.visible = false
	sfx.play_click()


func _close_page() -> void:
	_page_kind = PAGE_NONE
	_hide_pages()
	title_overlay.visible = (_screen == Screen.MENU)
	game_over_overlay.visible = (_screen == Screen.GAMEOVER)
	if _pause_overlay:
		_pause_overlay.visible = (_screen == Screen.PAUSED)
	sfx.play_click()


func _show_menu() -> void:
	_time_token += 1
	Engine.time_scale = 1.0
	_trauma = 0.0
	world.position = Vector2.ZERO
	Global.is_playing = false
	Global.is_paused = false
	spawner.reset_spawner()
	player.reset_player()
	fx.clear_all()
	title_best_label.text = ("BEST %s | WAVE %d" % [_fmt(Global.high_score), Global.best_wave]) if Global.high_score > 0 else "NO RUNS YET"
	_refresh_daily_button()
	_refresh_stats_labels()
	_show_screen(Screen.MENU)
	_attract_spawn_t = 0.4
	_menu_channel_t = 0.0
	_panel_in(title_overlay)
	start_button.grab_focus.call_deferred()


func _start_game(daily: bool = false) -> void:
	_time_token += 1
	Engine.time_scale = 1.0
	_trauma = 0.0
	world.position = Vector2.ZERO
	_run_daily = daily
	if daily:
		var date: String = _today()
		Global.current_run_is_daily = true
		Global.current_run_date = date
		seed(_daily_seed(date))
	else:
		Global.current_run_is_daily = false
		Global.current_run_date = ""
	get_viewport().gui_release_focus()
	_hide_pages()
	fx.clear_all()
	spawner.reset_spawner()
	player.reset_player()
	Global.reset_game()
	_show_screen(Screen.PLAYING)
	_drift_pulse = 8.0
	_survival_acc = 0.0
	_graze_pitch = 1.0
	_show_banner("WAVE 1", Global.get_channel_color(Global.active_channel))
	if not Global.seen_onboarding and not daily:
		_start_onboarding()
		_show_toast("FOLLOW THE HINTS BELOW", COL_GOLD, true)
	else:
		_stop_onboarding()
		_show_toast("MATCH THE SHAPE TO PHASE THROUGH", Global.get_channel_color(Global.active_channel))
	sfx.play_click()


func _set_paused(on: bool) -> void:
	if on:
		if _screen != Screen.PLAYING or _page_kind != PAGE_NONE:
			return
		Global.is_paused = true
		_screen = Screen.PAUSED
		_pause_score_label.text = "SCORE %s | WAVE %d | BEST %s" % [_fmt(Global.score), Global.level, _fmt(Global.high_score)]
		_pause_overlay.visible = true
		_pause_button.visible = false
		_panel_in(_pause_overlay)
		if _resume_button:
			_resume_button.grab_focus.call_deferred()
		sfx.play_click()
	else:
		if _screen != Screen.PAUSED:
			return
		Global.is_paused = false
		_screen = Screen.PLAYING
		_pause_overlay.visible = false
		_pause_button.visible = true
		if _restart_armed:
			_restart_armed = false
			_restart_button.text = "RESTART"
		sfx.play_click()


func _toggle_pause() -> void:
	if _screen == Screen.PLAYING:
		_set_paused(true)
	elif _screen == Screen.PAUSED:
		_set_paused(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_handle_back()
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_P:
			if _page_kind != PAGE_NONE:
				_close_page()
			else:
				_toggle_pause()


func _handle_back() -> void:
	if _page_kind != PAGE_NONE:
		_close_page()
	elif _screen == Screen.PLAYING:
		_set_paused(true)
	elif _screen == Screen.PAUSED:
		_set_paused(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		Global.save_progress()
		if _screen == Screen.PLAYING and _page_kind == PAGE_NONE:
			_set_paused(true)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Global.save_progress()


# --------------------------------------------------------------------------
# Per-frame
# --------------------------------------------------------------------------

func _process(delta: float) -> void:
	delta = clampf(minf(delta, 0.05), 0.0, 0.05)
	_elapsed += delta
	_graze_pitch = lerpf(_graze_pitch, 1.0, delta * 1.8)

	_drift_pulse = maxf(_drift_pulse - delta * 38.0, 0.0)
	_flash_amount = maxf(_flash_amount - delta * 4.5, 0.0)

	# Trauma shake on the whole world
	_trauma = maxf(_trauma - delta * 1.4, 0.0)
	if _trauma > 0.001:
		var s: float = _trauma * _trauma * 26.0
		world.position = Vector2(randf_range(-s, s), randf_range(-s, s))
	else:
		world.position = Vector2.ZERO

	# Shader drivers
	shader_rect.visible = Global.shader_on
	if Global.shader_on:
		var mat := shader_rect.material as ShaderMaterial
		if mat:
			var base_drift: float = minf(1.2 + float(Global.level - 1) * 0.35, 4.0)
			if _screen == Screen.MENU:
				base_drift += 2.0 + sin(_elapsed * 1.4) * 0.8
			var pulse_eff: float = _drift_pulse * (0.4 if Global.reduced_flash else 1.0)
			mat.set_shader_parameter("drift_strength", minf(base_drift + pulse_eff, 7.0))
			mat.set_shader_parameter("active_channel", Global.active_channel)
			var flash_eff: float = _flash_amount * (0.15 if Global.reduced_flash else 1.0)
			mat.set_shader_parameter("flash_amount", flash_eff)
			mat.set_shader_parameter("glitch_amount", flash_eff * 0.6)
			mat.set_shader_parameter("flash_tint",
				Vector3(_flash_tint.r, _flash_tint.g, _flash_tint.b))
			var target_col: Color = Global.get_channel_color(Global.active_channel)
			_active_color_smooth = _active_color_smooth.lerp(target_col, clampf(delta * 8.0, 0.0, 1.0))
			mat.set_shader_parameter("active_color",
				Vector3(_active_color_smooth.r, _active_color_smooth.g, _active_color_smooth.b))
			mat.set_shader_parameter("tint_amount", minf(0.045 + pulse_eff * 0.008, 0.12))
			mat.set_shader_parameter("vignette_strength", 0.24)
			var danger_target: float = 1.0 if (Global.is_playing and Global.hp == 1) else 0.0
			_danger_smooth = lerpf(_danger_smooth, danger_target, clampf(delta * 4.0, 0.0, 1.0))
			mat.set_shader_parameter("danger_pulse", _danger_smooth)
			var fever_target: float = 1.0 if Global.fever_active else 0.0
			_fever_smooth = lerpf(_fever_smooth, fever_target, clampf(delta * 3.0, 0.0, 1.0))
			mat.set_shader_parameter("fever_glow", _fever_smooth)
			var lines_target: float = 0.15 if _screen == Screen.MENU else 0.0
			if Global.fever_active:
				lines_target = 0.55
			elif Global.level >= 4 and Global.is_playing:
				lines_target = 0.18
			_speed_lines_val = lerpf(_speed_lines_val, lines_target, clampf(delta * 3.0, 0.0, 1.0))
			mat.set_shader_parameter("speed_lines", _speed_lines_val)

	# Menu attract mode: orbiting core + demo hazards + silent channel cycling
	if _screen == Screen.MENU and _page_kind == PAGE_NONE:
		_attract_t += delta
		player.position = Vector2(
			540.0 + sin(_attract_t * 0.9) * 300.0,
			1580.0 + sin(_attract_t * 1.7) * 90.0)
		_menu_channel_t += delta
		if _menu_channel_t >= 2.0:
			_menu_channel_t = 0.0
			Global.set_channel(Global.get_next_channel(Global.active_channel), true)
			player.trigger_phase_pulse()
			fx.ring(player.global_position, Global.get_channel_color(Global.active_channel),
				130.0, 0.8, 4.0)
		_attract_spawn_t -= delta
		if _attract_spawn_t <= 0.0:
			_attract_spawn_t = randf_range(1.2, 1.9)
			var hz: HazardBar = spawner._spawn_hazard(randi() % 3,
				Vector2(randf_range(180.0, 900.0), -40.0),
				Vector2(randf_range(-60.0, 60.0), randf_range(240.0, 340.0)),
				Vector2(randf_range(260.0, 420.0), 34.0))
			if hz:
				hz.demo_mode = true

	if _screen == Screen.PLAYING and not Global.is_paused:
		_survival_acc += delta
		if _survival_acc >= 1.0:
			_survival_acc -= 1.0
			Global.add_flat_score(10)
		if Global.combo > 1:
			combo_label.text = "x%d COMBO %.1fs" % [Global.combo, maxf(Global.combo_time_left, 0.0)]
			combo_label.visible = true
		if Global.hp == 1:
			var p: float = 0.65 + 0.35 * sin(_elapsed * 8.0)
			hp_label.modulate = Color(1.0, p, p)
		else:
			hp_label.modulate = Color.WHITE
		_poll_onboarding(delta)

	_fever_label.visible = Global.fever_active and _screen == Screen.PLAYING
	if _fever_label.visible:
		_fever_label.text = "FEVER x%d!" % Global.get_score_mult()
		_fever_label.modulate.a = 0.75 + 0.25 * sin(_elapsed * 10.0)
	var show_fever_bar: bool = _screen == Screen.PLAYING and (Global.fever_active or Global.fever_meter > 1.0)
	_fever_bar_bg.visible = show_fever_bar
	_fever_bar_fg.visible = show_fever_bar
	if show_fever_bar:
		_fever_bar_fg.scale.x = 1.0 if Global.fever_active else clampf(Global.fever_meter / 100.0, 0.0, 1.0)
		if Global.fever_active:
			_fever_bar_fg.color = COL_GOLD.lerp(Color.WHITE, 0.5 + 0.5 * sin(_elapsed * 10.0))
		else:
			_fever_bar_fg.color = COL_GOLD
	if music:
		music.set_mode(_screen != Screen.PLAYING, Global.fever_active)

	if _reset_armed:
		_reset_arm_t -= delta
		if _reset_arm_t <= 0.0:
			_reset_armed = false
			if _reset_button:
				_reset_button.text = "RESET PROGRESS"
	if _restart_armed:
		_restart_arm_t -= delta
		if _restart_arm_t <= 0.0:
			_restart_armed = false
			if _restart_button:
				_restart_button.text = "RESTART"


# --------------------------------------------------------------------------
# FX helpers
# --------------------------------------------------------------------------

func _add_trauma(amount: float) -> void:
	if not Global.shake_on:
		return
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _apply_time_scale(scale_value: float, duration: float) -> void:
	_time_token += 1
	var tok: int = _time_token
	Engine.time_scale = scale_value
	await get_tree().create_timer(duration, true, false, true).timeout
	if tok == _time_token:
		Engine.time_scale = 1.0


func _panel_in(ctrl: Control) -> void:
	if ctrl == null or ctrl.size.x < 10.0:
		return
	if _screen_tween and _screen_tween.is_valid():
		_screen_tween.kill()
	ctrl.pivot_offset = Vector2(ctrl.size.x * 0.5, ctrl.size.y * 0.5)
	ctrl.modulate.a = 0.0
	ctrl.scale = Vector2(0.94, 0.94)
	_screen_tween = create_tween()
	_screen_tween.set_parallel(true)
	_screen_tween.tween_property(ctrl, "modulate:a", 1.0, 0.18)
	_screen_tween.tween_property(ctrl, "scale", Vector2.ONE, 0.24) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_banner(text: String, col: Color) -> void:
	_wave_banner.text = text
	_wave_banner.add_theme_color_override("font_color", col)
	_wave_banner.visible = true
	_wave_banner.modulate.a = 1.0
	_wave_banner.pivot_offset = Vector2(540.0, 80.0)
	_wave_banner.scale = Vector2(1.4, 1.4)
	if _banner_scale_tween and _banner_scale_tween.is_valid():
		_banner_scale_tween.kill()
	if _banner_fade_tween and _banner_fade_tween.is_valid():
		_banner_fade_tween.kill()
	_banner_scale_tween = create_tween()
	_banner_scale_tween.tween_property(_wave_banner, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_fade_tween = create_tween()
	_banner_fade_tween.tween_interval(0.95)
	_banner_fade_tween.tween_property(_wave_banner, "modulate:a", 0.0, 0.4)
	_banner_fade_tween.tween_callback(_hide_banner)


func _hide_banner() -> void:
	_wave_banner.visible = false


func _show_toast(message: String, col: Color, priority: bool = false) -> void:
	if not priority and _elapsed < _toast_lock_until:
		return
	if priority:
		_toast_lock_until = _elapsed + 1.2
	toast_label.text = message
	toast_label.add_theme_color_override("font_color", col)
	toast_label.modulate.a = 1.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(clampf(0.4 + float(message.length()) * 0.035, 0.6, 1.6))
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.45)


func _kind_color(kind: int) -> Color:
	match kind:
		PrismShard.KIND_HEAL:
			return Color(0.35, 1.0, 0.55)
		PrismShard.KIND_MAGNET:
			return Color(0.55, 0.65, 1.0)
		PrismShard.KIND_CHRONO:
			return Color(0.75, 0.55, 1.0)
		PrismShard.KIND_NOVA:
			return Color(1.0, 0.62, 0.18)
		_:
			return Color(1.0, 0.96, 0.55)


# --------------------------------------------------------------------------
# HUD handlers
# --------------------------------------------------------------------------

func _refresh_hud() -> void:
	_on_score_changed(Global.score)
	_on_high_score_changed(Global.high_score)
	_on_level_changed(Global.level)
	_on_hp_changed(Global.hp, Global.MAX_HP)
	_on_combo_changed(Global.combo)
	_on_channel_changed(Global.active_channel)


func _on_score_changed(new_score: int) -> void:
	score_label.text = "SCORE %s" % _fmt(new_score)
	if score_label.size.x > 10.0:
		score_label.pivot_offset = score_label.size * 0.5
		if _score_pop_tween and _score_pop_tween.is_valid():
			_score_pop_tween.kill()
		score_label.scale = Vector2(1.16, 1.16)
		_score_pop_tween = create_tween()
		_score_pop_tween.tween_property(score_label, "scale", Vector2.ONE, 0.14)


func _on_high_score_changed(new_best: int) -> void:
	best_label.text = "BEST %s" % _fmt(new_best)


func _on_level_changed(new_level: int) -> void:
	wave_label.text = "WAVE %d" % new_level


func _on_combo_changed(new_combo: int) -> void:
	combo_label.text = "x%d COMBO" % new_combo
	combo_label.visible = new_combo > 1
	if new_combo >= 5:
		combo_label.add_theme_color_override("font_color", COL_GOLD)
	if new_combo == 4 or new_combo == 8:
		if Global.is_playing:
			_show_toast("COMBO x%d!" % new_combo, COL_GOLD, true)


func _on_combo_expired() -> void:
	if Global.is_playing:
		_show_toast("COMBO LOST", COL_SLATE)


func _on_hp_changed(new_hp: int, max_hp: int) -> void:
	var pips: String = "SHIELD "
	for i in range(max_hp):
		pips += "I" if i < new_hp else "-"
	hp_label.text = pips


func _on_channel_changed(new_channel: int) -> void:
	var col: Color = Global.get_channel_color(new_channel)
	channel_label.text = "PHASE: %s - %s" % [
		Global.get_channel_name(new_channel), Global.get_channel_shape(new_channel)]
	channel_label.add_theme_color_override("font_color", Color.WHITE)
	if _channel_style:
		_channel_style.bg_color = col.darkened(0.55)
		_channel_style.border_color = col
		channel_label.add_theme_stylebox_override("normal", _channel_style)


func _on_fever_changed(active: bool) -> void:
	if active and Global.is_playing:
		_show_toast("FEVER! SCORE x%d" % Global.get_score_mult(), COL_GOLD, true)
		_drift_pulse = maxf(_drift_pulse, 6.0)
		fx.ring(player.global_position, COL_GOLD, 300.0, 0.6, 6.0)
		fx.burst(player.global_position, COL_GOLD, 26, 420.0, 0.6, 5.0)
		sfx.play_fever()


func _on_magnet_changed(active: bool) -> void:
	if active and Global.is_playing:
		_show_toast("MAGNET ACTIVE", Color(0.55, 0.65, 1.0), true)


# --------------------------------------------------------------------------
# Player / spawner event handlers
# --------------------------------------------------------------------------

func _on_player_phase_shifted(new_channel: int) -> void:
	_drift_pulse = maxf(_drift_pulse, 7.0)
	_flash_amount = maxf(_flash_amount, 0.3)
	_flash_tint = Global.get_channel_color(new_channel)
	_add_trauma(0.12)
	var col: Color = Global.get_channel_color(new_channel)
	fx.ring(player.global_position, col, 110.0, 0.4, 4.5)
	fx.burst(player.global_position, col, 8, 240.0, 0.35, 4.0)
	sfx.play_phase()
	if _ob_step == 1:
		_ob_phased = true


func _on_player_damaged() -> void:
	_add_trauma(1.0)
	_apply_time_scale(0.15, 0.07)
	_drift_pulse = maxf(_drift_pulse, 9.0)
	_flash_amount = maxf(_flash_amount, 0.55)
	_flash_tint = Color(1.0, 0.3, 0.35)
	var col: Color = Global.get_channel_color(Global.active_channel)
	fx.burst(player.global_position, Color(1.0, 0.3, 0.4), 30, 480.0, 0.55, 5.5)
	fx.burst(player.global_position, col, 14, 340.0, 0.45, 4.5)
	fx.ring(player.global_position, Color(1.0, 0.3, 0.4), 190.0, 0.5, 6.0)
	fx.popup(player.global_position, "-1 SHIELD", Color(1.0, 0.35, 0.45))
	if Global.hp == 1 and Global.is_playing:
		_show_toast("LAST SHIELD!", Color(1.0, 0.3, 0.4), true)
	sfx.play_hurt()
	if music:
		music.duck()
	_graze_pitch = 1.0


func _on_player_grazed(pos: Vector2, channel: int, gained: int) -> void:
	var col: Color = Global.get_channel_color(channel)
	_drift_pulse = maxf(_drift_pulse, 4.0)
	fx.burst(pos, col, 12, 270.0, 0.4, 4.0)
	fx.popup(pos, "%s GRAZE +%d" % [Global.get_channel_tag(channel), gained], col)
	_graze_pitch = minf(_graze_pitch + 0.06, 1.5)
	sfx.play_graze(_graze_pitch)
	if _ob_step == 2:
		_ob_grazed = true


func _on_player_skimmed(pos: Vector2, channel: int, gained: int) -> void:
	_drift_pulse = maxf(_drift_pulse, 4.0)
	fx.burst(pos, Color(0.85, 0.9, 1.0), 8, 220.0, 0.35, 3.5)
	fx.popup(pos, "SKIM +%d" % gained, Color(0.85, 0.9, 1.0))
	sfx.play_graze(clampf(_graze_pitch * 0.85, 0.8, 1.3))


func _on_shard_collected(pos: Vector2, kind: int, gained: int) -> void:
	var col: Color = _kind_color(kind)
	fx.burst(pos, col, 20, 380.0, 0.5, 5.0)
	fx.ring(pos, col, 90.0, 0.4, 4.0)
	var label_text: String = "PRISM +%d" % gained
	match kind:
		PrismShard.KIND_HEAL:
			sfx.play_heal()
		PrismShard.KIND_MAGNET:
			label_text = "MAGNET +%d" % gained
			sfx.play_shard(Global.combo)
		PrismShard.KIND_CHRONO:
			label_text = "CHRONO +%d" % gained
		PrismShard.KIND_NOVA:
			label_text = "NOVA +%d" % gained
		_:
			sfx.play_shard(Global.combo)
	fx.popup(pos, label_text, col)


func _on_chain_completed(_pos: Vector2) -> void:
	fx.popup(player.global_position + Vector2(0.0, -54.0), "CHAIN +500", COL_GOLD)
	fx.ring(player.global_position, COL_GOLD, 210.0, 0.55, 5.5)
	sfx.play_wave()


func _on_powerup_collected(pos: Vector2, kind: int) -> void:
	if kind == PrismShard.KIND_CHRONO:
		_apply_time_scale(0.45, 3.0)
		_show_toast("CHRONO SLOW-MO", Color(0.75, 0.55, 1.0), true)
		fx.ring(pos, Color(0.75, 0.55, 1.0), 240.0, 0.6, 5.5)
		sfx.play_fever()
	elif kind == PrismShard.KIND_NOVA:
		var cleared: int = spawner.clear_hazards()
		_add_trauma(0.7)
		_flash_amount = maxf(_flash_amount, 0.5)
		_flash_tint = Color(1.0, 0.62, 0.18)
		fx.ring(pos, Color(1.0, 0.62, 0.18), 560.0, 0.7, 7.0)
		fx.burst(pos, Color(1.0, 0.62, 0.18), 36, 560.0, 0.6, 6.0)
		_show_toast("NOVA CLEARED %d!" % cleared, Color(1.0, 0.62, 0.18), true)
		sfx.play_wave()


func _on_wave_advanced(new_level: int) -> void:
	_drift_pulse = maxf(_drift_pulse, 8.0)
	_add_trauma(0.35)
	_show_banner("WAVE %d" % new_level, Global.get_channel_color(Global.active_channel))
	fx.ring(player.global_position, Global.get_channel_color(Global.active_channel),
		380.0, 0.7, 5.0)
	sfx.play_wave()


func _on_gate_started(tier: int) -> void:
	_show_banner("CHROMA GATE", COL_GOLD)
	_show_toast("TIER %d - MATCH OR TAP-SHIFT!" % tier, COL_GOLD, true)
	_add_trauma(0.5)
	sfx.play_fever()


func _on_gate_cleared() -> void:
	_show_banner("GATE CLEARED!", COL_GOLD)
	fx.ring(player.global_position, COL_GOLD, 320.0, 0.7, 6.0)
	fx.burst(player.global_position, COL_GOLD, 30, 460.0, 0.6, 5.0)
	sfx.play_wave()


func _on_game_over(final_score: int, is_new_best: bool) -> void:
	_screen = Screen.GAMEOVER
	Global.is_paused = false
	fx.burst(player.global_position, Color(1.0, 0.3, 0.4), 42, 540.0, 0.7, 6.0)
	fx.ring(player.global_position, Global.get_channel_color(Global.active_channel),
		270.0, 0.7, 6.0)
	_time_token += 1
	var tok: int = _time_token
	Engine.time_scale = 0.25
	await get_tree().create_timer(0.5, true, false, true).timeout
	if tok != _time_token:
		return
	Engine.time_scale = 1.0
	spawner.reset_spawner()
	player.visible = false
	final_score_label.text = _fmt(final_score)
	final_best_label.text = "BEST %s\nWAVE %d | TIME %s | MAX COMBO x%d\nGRAZES %d | PRISMS %d" % [
		_fmt(Global.high_score), Global.level, _fmt_time(int(Global.run_time)), Global.run_max_combo,
		Global.run_grazes, Global.run_shards]
	if _run_daily:
		final_best_label.text += "\nDAILY - %s" % _date_label(Global.current_run_date)
	new_best_label.visible = is_new_best
	_show_screen(Screen.GAMEOVER)
	_panel_in(game_over_overlay)
	retry_button.grab_focus.call_deferred()
	sfx.play_gameover()


# --------------------------------------------------------------------------
# Buttons / settings / stats / daily
# --------------------------------------------------------------------------

func _on_start_pressed() -> void:
	_start_game(false)


func _on_retry_pressed() -> void:
	_start_game(_run_daily)


func _on_daily_pressed() -> void:
	_start_game(true)


func _on_restart_pressed() -> void:
	if not _restart_armed:
		_restart_armed = true
		_restart_arm_t = 3.0
		_restart_button.text = "TAP AGAIN TO RESTART"
		sfx.play_click()
		return
	_restart_armed = false
	_restart_button.text = "RESTART"
	_start_game(_run_daily)


func _on_resume_pressed() -> void:
	_set_paused(false)


func _on_pause_button_pressed() -> void:
	_toggle_pause()


func _on_menu_pressed() -> void:
	sfx.play_click()
	_show_menu()


func _on_quit_to_menu_pressed() -> void:
	sfx.play_click()
	Global.abandon_run()
	_show_menu()


func _on_how_pressed() -> void:
	_open_page(PAGE_HOW)


func _on_settings_pressed() -> void:
	_open_page(PAGE_SETTINGS)


func _on_stats_pressed() -> void:
	_open_page(PAGE_STATS)


func _on_page_back_pressed() -> void:
	_close_page()


func _on_replay_tutorial_pressed() -> void:
	Global.seen_onboarding = false
	_close_page()
	_start_game(false)


func _on_setting_toggled(on: bool, key: String) -> void:
	match key:
		"sound":
			Global.sound_on = on
		"vibrate":
			Global.vibrate_on = on
		"shake":
			Global.shake_on = on
		"reduced_flash":
			Global.reduced_flash = on
		"shader":
			Global.shader_on = on
		"music":
			Global.music_on = on
	var cb: CheckButton = _toggle_by_key.get(key) as CheckButton
	if cb:
		cb.text = "%s: %s" % [String(cb.get_meta("base_label")), "ON" if on else "OFF"]
	Global.save_progress()
	if key == "sound" and on:
		sfx.play_click()


func _refresh_stats_labels() -> void:
	if _stats_labels.size() < 7:
		return
	_stats_labels[0].text = "BEST SCORE  %s" % _fmt(Global.high_score)
	_stats_labels[1].text = "BEST WAVE  %d" % Global.best_wave
	_stats_labels[2].text = "RUNS  %d" % Global.total_runs
	_stats_labels[3].text = "DAILY RUNS  %d  |  BEST  %s" % [
		Global.daily_runs, _fmt(Global.best_daily_score)]
	if Global.last_daily_date != "":
		_stats_labels[3].text += "  (%s)" % _date_label(Global.last_daily_date)
	_stats_labels[4].text = "GRAZES  %s" % _fmt(Global.total_grazes)
	_stats_labels[5].text = "PRISMS  %s" % _fmt(Global.total_shards)
	_stats_labels[6].text = "TIME DRIFTED  %s" % _fmt_time(Global.total_time_sec)


func _on_reset_stats_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_arm_t = 3.0
		_reset_button.text = "TAP AGAIN TO CONFIRM"
		sfx.play_click()
		return
	_reset_armed = false
	_reset_button.text = "RESET PROGRESS"
	Global.reset_stats()
	_refresh_stats_labels()
	title_best_label.text = ("BEST %s | WAVE %d" % [_fmt(Global.high_score), Global.best_wave]) if Global.high_score > 0 else "NO RUNS YET"
	sfx.play_click()


func _on_copy_score_pressed() -> void:
	var txt: String = "CHROMATIC DRIFT - SCORE %s | WAVE %d (BEST %s) | GRAZES %d | PRISMS %d #ChromaticDrift" % [
		_fmt(Global.score), Global.level, _fmt(Global.high_score),
		Global.run_grazes, Global.run_shards]
	if _run_daily:
		txt = txt.replace(" #ChromaticDrift", " | DAILY %s #ChromaticDrift" % _date_label(Global.current_run_date))
	DisplayServer.clipboard_set(txt)
	_copy_button.text = "COPIED!"
	sfx.play_click()
	await get_tree().create_timer(1.5).timeout
	if is_instance_valid(_copy_button):
		_copy_button.text = "COPY SCORE"


func _refresh_daily_button() -> void:
	if _daily_button == null:
		return
	var today: String = _today()
	var label_text: String = "DAILY - %s" % _date_label(today)
	if Global.last_daily_date == today:
		label_text += " | DONE - BEST %s" % _fmt(Global.best_daily_score)
	_daily_button.text = label_text


func _today() -> String:
	return Time.get_date_string_from_system()


func _daily_seed(date: String) -> int:
	return absi(date.hash()) % 900000 + 1


func _date_label(date: String) -> String:
	var parts: PackedStringArray = date.split("-")
	if parts.size() != 3:
		return date
	var month_idx: int = clampi(int(parts[1]) - 1, 0, 11)
	return "%s %s" % [MONTHS[month_idx], parts[2]]


# --------------------------------------------------------------------------
# Onboarding
# --------------------------------------------------------------------------

func _start_onboarding() -> void:
	_ob_step = 0
	_ob_timer = 0.0
	_ob_start_pos = player.position
	_ob_phased = false
	_ob_grazed = false
	_ob_label.visible = true
	_ob_skip_button.visible = true
	_ob_set_text()


func _stop_onboarding() -> void:
	_ob_step = -1
	if _ob_label:
		_ob_label.visible = false
	if _ob_skip_button:
		_ob_skip_button.visible = false


func _finish_onboarding() -> void:
	_stop_onboarding()
	Global.seen_onboarding = true
	Global.save_progress()
	sfx.play_click()


func _ob_set_text() -> void:
	match _ob_step:
		0:
			_ob_label.text = "1/3 - DRAG anywhere to steer the core."
		1:
			_ob_label.text = "2/3 - TAP to shift phase:\nRED triangle -> GREEN diamond -> BLUE circle"
		2:
			_ob_label.text = "3/3 - Fly through the matching HOLLOW bar to graze."


func _poll_onboarding(delta: float) -> void:
	if _ob_step < 0:
		return
	_ob_label.visible = true
	_ob_skip_button.visible = true
	_ob_timer += delta
	var advance: bool = false
	match _ob_step:
		0:
			if player.position.distance_to(_ob_start_pos) > 120.0 or _ob_timer >= 6.0:
				advance = true
		1:
			if _ob_phased or _ob_timer >= 6.0:
				advance = true
		2:
			if _ob_grazed or _ob_timer >= 5.0:
				advance = true
	if advance:
		_ob_step += 1
		_ob_timer = 0.0
		if _ob_step >= 3:
			_finish_onboarding()
		else:
			_ob_set_text()


# --------------------------------------------------------------------------
# Formatting helpers
# --------------------------------------------------------------------------

func _fmt(n: int) -> String:
	var neg: bool = n < 0
	var digits: String = str(absi(n))
	var out: String = ""
	var count: int = 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if neg else "") + out


func _fmt_time(total_sec: int) -> String:
	var m: int = total_sec / 60
	var s: int = total_sec % 60
	return "%d:%02d" % [m, s]
