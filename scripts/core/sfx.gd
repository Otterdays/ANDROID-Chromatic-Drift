extends Node
class_name SfxBank

## Tiny synthesized SFX bank: all tones are generated in code at startup
## (16-bit WAV data), so the game needs zero audio assets. A small pool of
## AudioStreamPlayers prevents clicks from cutting each other off.

const MIX_RATE: int = 22050
const POOL_SIZE: int = 8

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_streams["click"] = _make_sweep(900.0, 700.0, 0.07, 0.35)
	_streams["phase"] = _make_sweep(520.0, 980.0, 0.13, 0.5)
	_streams["graze"] = _make_sweep(880.0, 1440.0, 0.11, 0.42)
	_streams["shard"] = _make_sweep(1180.0, 1980.0, 0.16, 0.5)
	_streams["heal"] = _make_sweep(660.0, 990.0, 0.22, 0.5)
	_streams["hurt"] = _make_hurt()
	_streams["wave"] = _make_arpeggio([660.0, 880.0, 1320.0], 0.09, 0.45)
	_streams["fever"] = _make_arpeggio([880.0, 1100.0, 1460.0, 1760.0], 0.07, 0.45)
	_streams["gameover"] = _make_sweep(440.0, 110.0, 0.6, 0.5)


func play_click() -> void:
	_play("click", 1.0)


func play_phase() -> void:
	_play("phase", 1.0)


func play_graze(streak_pitch: float = 1.0) -> void:
	_play("graze", clampf(streak_pitch, 0.85, 1.6))


func play_shard(combo: int = 1) -> void:
	_play("shard", clampf(0.92 + float(combo) * 0.045, 0.95, 1.35))


func play_heal() -> void:
	_play("heal", 1.0)


func play_hurt() -> void:
	_play("hurt", 1.0)


func play_wave() -> void:
	_play("wave", 1.0)


func play_fever() -> void:
	_play("fever", 1.0)


func play_gameover() -> void:
	_play("gameover", 1.0)


func _play(stream_name: String, pitch: float) -> void:
	if not Global.sound_on:
		return
	if not _streams.has(stream_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[stream_name]
			p.pitch_scale = pitch * randf_range(0.98, 1.02)
			p.volume_db = -11.0
			p.play()
			return


func _make_hurt() -> AudioStreamWAV:
	var frames: int = int(MIX_RATE * 0.28)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase: float = 0.0
	for i in range(frames):
		var t: float = float(i) / float(maxi(frames, 1))
		var freq: float = lerpf(220.0, 65.0, t)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(PI * minf(t * 1.15, 1.0))
		var noise: float = randf_range(-1.0, 1.0) * (1.0 - t) * 0.5
		var sample: float = (sin(phase) * 0.7 + noise * 0.4) * 0.65 * env
		data = _write_sample(data, i, sample)
	return _wrap_stream(data)


func _make_sweep(f0: float, f1: float, duration: float, volume: float) -> AudioStreamWAV:
	var frames: int = int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase: float = 0.0
	for i in range(frames):
		var t: float = float(i) / float(maxi(frames, 1))
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(MIX_RATE)
		var env: float = sin(PI * minf(t * 1.15, 1.0))
		var sample: float = sin(phase) * volume * env
		sample += 0.35 * sin(phase * 2.0) * volume * env
		data = _write_sample(data, i, sample)
	return _wrap_stream(data)


func _make_arpeggio(freqs: Array, note_duration: float, volume: float) -> AudioStreamWAV:
	var note_frames: int = int(MIX_RATE * note_duration)
	var frames: int = note_frames * freqs.size()
	var data := PackedByteArray()
	data.resize(frames * 2)
	var idx: int = 0
	for f in freqs:
		var freq: float = float(f)
		for i in range(note_frames):
			var t: float = float(i) / float(maxi(note_frames, 1))
			var env: float = sin(PI * minf(t * 1.2, 1.0))
			var sample: float = (sin(TAU * freq * float(i) / float(MIX_RATE)) * 0.8
				+ sin(TAU * freq * 2.0 * float(i) / float(MIX_RATE)) * 0.25) * volume * env
			data = _write_sample(data, idx, sample)
			idx += 1
	return _wrap_stream(data)


func _write_sample(data: PackedByteArray, frame_index: int, sample: float) -> PackedByteArray:
	var v: int = int(clampf(sample, -1.0, 1.0) * 32767.0)
	var u: int = v & 0xFFFF
	data[frame_index * 2] = u & 0xFF
	data[frame_index * 2 + 1] = (u >> 8) & 0xFF
	return data


func _wrap_stream(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
