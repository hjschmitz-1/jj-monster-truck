extends Node
## Autoload: cheerful sound effects synthesized in code (nothing to download).

const RATE := 22050

var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var engine_stream: AudioStreamWAV


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_sounds["chime"] = _notes([1318.5, 1975.5], 0.09, 0.25, "sine", 0.5)
	_sounds["fanfare"] = _notes([523.3, 659.3, 784.0, 1046.5], 0.1, 0.35, "triangle", 0.5)
	_sounds["boing"] = _sweep(220.0, 660.0, 0.25, 0.5, true)
	_sounds["land"] = _sweep(140.0, 50.0, 0.18, 0.7, false)
	_sounds["click"] = _notes([880.0], 0.05, 0.08, "square", 0.25)
	engine_stream = _engine()


func play(sound: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not _sounds.has(sound):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[sound]
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


func _wave(kind: String, phase: float) -> float:
	match kind:
		"square":
			return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		"triangle":
			return 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0
		"saw":
			return 2.0 * fmod(phase, 1.0) - 1.0
	return sin(phase * TAU)


## A little melody: each note starts `step` seconds after the last and rings for `ring`.
func _notes(freqs: Array, step: float, ring: float, kind: String, vol: float) -> AudioStreamWAV:
	var total := step * (freqs.size() - 1) + ring
	var buf := PackedFloat32Array()
	buf.resize(int(total * RATE))
	for n in freqs.size():
		var start := int(n * step * RATE)
		var length := int(ring * RATE)
		for i in length:
			var t := float(i) / RATE
			var env := minf(1.0, t * 200.0) * exp(-t * 8.0)
			var idx := start + i
			if idx < buf.size():
				buf[idx] += _wave(kind, freqs[n] * t) * env * vol
	return _to_wav(buf)


## A pitch slide. `wobble` adds a springy vibrato for the boing.
func _sweep(f0: float, f1: float, dur: float, vol: float, wobble: bool) -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(dur * RATE))
	var phase := 0.0
	for i in buf.size():
		var t := float(i) / RATE
		var k := t / dur
		var f := lerpf(f0, f1, k)
		if wobble:
			f *= 1.0 + 0.25 * sin(t * 60.0) * (1.0 - k)
		phase += f / RATE
		var env := minf(1.0, t * 300.0) * (1.0 - k)
		buf[i] = sin(phase * TAU) * env * vol
	return _to_wav(buf)


## One second of rumbly engine sound that loops seamlessly (whole cycles only).
func _engine() -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(RATE)
	for i in RATE:
		var t := float(i) / RATE
		var s := _wave("saw", 55.0 * t) * 0.5 + _wave("square", 110.0 * t) * 0.15 + sin(t * TAU * 27.0) * 0.35
		buf[i] = s * 0.35
	var wav := _to_wav(buf)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = RATE
	return wav


func _to_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav
