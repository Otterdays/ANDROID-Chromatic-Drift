extends Node
class_name MusicBank

## Generative synthwave loop rendered in code at startup (zero assets).
## One seamless 4-bar loop (Am - F - C - G) at 112 BPM: detuned pad,
## eighth-note sub bass, 16th arp that builds over the loop, kick + hats.
## Rendering uses a 1024-entry sine table, so startup stays fast.
## Menu / game / fever adaptation is pitch + volume lerp on one player.

const MIX_RATE: int = 22050
const BPM: float = 112.0
const BARS: int = 4
const CHORD_ROOTS: Array[float] = [110.0, 87.31, 130.81, 98.0]
const CHORD_TONES: Array = [
	[220.0, 261.63, 329.63],
	[174.61, 220.0, 261.63],
	[261.63, 329.63, 392.0],
	[196.0, 246.94, 293.66],
]
const ARP_PATTERN: Array[int] = [0, 1, 2, 1, 0, 1, 2, 1, 0, 1, 2, 1, 2, 1, 0, 1]

var _player: AudioStreamPlayer = null
var _sine_table: PackedFloat32Array = PackedFloat32Array()
var _is_menu: bool = true
var _is_fever: bool = false
var _duck_t: float = 0.0


func _ready() -> void:
	_sine_table.resize(1024)
	for i in range(1024):
		_sine_table[i] = sin(TAU * float(i) / 1024.0)
	_player = AudioStreamPlayer.new()
	_player.stream = _render_loop()
	_player.volume_db = -30.0
	add_child(_player)
	_player.play()


func set_mode(menu: bool, fever: bool) -> void:
	_is_menu = menu
	_is_fever = fever


func duck() -> void:
	_duck_t = 0.22


func _process(delta: float) -> void:
	if _player == null:
		return
	if _duck_t > 0.0:
		_duck_t = maxf(_duck_t - delta, 0.0)
	var target_db: float = -16.0
	var target_pitch: float = 1.0
	if not Global.music_on:
		target_db = -60.0
	elif _is_fever:
		target_db = -13.0
		target_pitch = 1.07
	elif _is_menu:
		target_db = -19.0
		target_pitch = 0.94
	if _duck_t > 0.0:
		target_db -= 4.5
	var db_k: float = clampf(delta * 2.5, 0.0, 1.0)
	_player.volume_db = lerpf(_player.volume_db, target_db, db_k)
	var pitch_k: float = clampf(delta * 1.5, 0.0, 1.0)
	_player.pitch_scale = lerpf(_player.pitch_scale, target_pitch, pitch_k)
	if not _player.playing and Global.music_on:
		_player.play()


func _sine(phase: float) -> float:
	var idx: int = int(phase * 162.974) % 1024
	return _sine_table[idx]


func _render_loop() -> AudioStreamWAV:
	var beat_dur: float = 60.0 / BPM
	var bar_dur: float = beat_dur * 4.0
	var total_dur: float = bar_dur * float(BARS)
	var frames: int = int(MIX_RATE * total_dur)
	var samples := PackedFloat32Array()
	samples.resize(frames)

	var pad_phases: Array[float] = [0.0, 0.0, 0.0]
	var bass_phase: float = 0.0
	var arp_phase: float = 0.0
	var kick_phase: float = 0.0
	var prev_beat: int = -1

	for i in range(frames):
		var t: float = float(i) / float(MIX_RATE)
		var bar: int = int(t / bar_dur) % BARS
		var bar_t: float = fmod(t, bar_dur) / bar_dur
		var beat_idx: int = int(t / beat_dur)
		var beat_t: float = fmod(t, beat_dur) / beat_dur
		var step16: float = beat_dur / 4.0
		var step_in_bar: int = int(fmod(t, bar_dur) / step16)
		var step_t: float = fmod(t, step16) / step16
		var eighth_t: float = fmod(t, beat_dur * 0.5) / (beat_dur * 0.5)

		var tones: Array = CHORD_TONES[bar]
		var root: float = CHORD_ROOTS[bar]

		# Pad: continuous phases (no clicks at chord changes), gentle bar swell.
		var pad_gain: float = 0.55 + 0.45 * sin(PI * bar_t)
		var pad: float = 0.0
		for v in range(3):
			var freq: float = float(tones[v])
			pad_phases[v] += TAU * freq / float(MIX_RATE)
			pad += (_sine(pad_phases[v]) + 0.4 * _sine(pad_phases[v] * 2.0)) * 0.085
		pad *= pad_gain

		# Bass: eighth-note pulse on the root.
		bass_phase += TAU * root / float(MIX_RATE)
		var bass_env: float = 0.25 + 0.75 * exp(-4.0 * eighth_t)
		var bass: float = (_sine(bass_phase) + 0.3 * _sine(bass_phase * 2.0)) * 0.30 * bass_env

		# Arp: 16ths, sparse in bars 1-2, full in bars 3-4 (build within the loop).
		var arp_gain: float = 0.35 if bar < 2 else 1.0
		var arp_idx: int = ARP_PATTERN[step_in_bar % 16]
		var arp_freq: float = float(tones[arp_idx % 3]) * (2.0 if step_in_bar >= 8 else 1.0)
		arp_phase += TAU * arp_freq / float(MIX_RATE)
		var arp: float = _sine(arp_phase) * 0.10 * arp_gain * exp(-5.0 * step_t)

		# Kick: pitch-dropping thump on every beat.
		if beat_idx != prev_beat:
			kick_phase = 0.0
			prev_beat = beat_idx
		var kick_freq: float = lerpf(120.0, 45.0, clampf(beat_t * 2.5, 0.0, 1.0))
		kick_phase += TAU * kick_freq / float(MIX_RATE)
		var kick_gain: float = 0.6 if bar == 0 else 1.0
		var kick: float = _sine(kick_phase) * 0.5 * kick_gain * exp(-8.0 * beat_t)

		# Hat: noise tick on offbeat 8ths.
		var hat: float = 0.0
		if step_in_bar % 4 == 2:
			hat = randf_range(-1.0, 1.0) * 0.10 * exp(-16.0 * step_t) * arp_gain

		var sample: float = tanh((pad + bass + arp + kick + hat) * 1.1) * 0.9
		samples[i] = sample

	# Wrap crossfade so the loop point is click-free.
	var fade: int = int(MIX_RATE * 0.03)
	for j in range(fade):
		var a_idx: int = frames - fade + j
		var w: float = float(j) / float(fade)
		samples[a_idx] = lerpf(samples[a_idx], samples[j], w)

	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in range(frames):
		var v: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		var u: int = v & 0xFFFF
		data[i * 2] = u & 0xFF
		data[i * 2 + 1] = (u >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frames
	return wav
