extends Node
## Lightweight procedural sound effects (no audio assets).
## Registered as the `Sfx` autoload. Tones are synthesized at runtime so the
## repo stays asset-free; playback is a no-op on the dummy audio driver.

var _players: Dictionary = {}


func _ready() -> void:
	_register("notify", 660.0, 0.08)
	_register("halt", 300.0, 0.16)
	_register("alarm", 220.0, 0.28)
	_register("success", 880.0, 0.12)
	_register("victory", 990.0, 0.45)
	_register("defeat", 150.0, 0.55)
	# React to global sim events.
	if has_node("/root/SimWorld"):
		var sw = get_node("/root/SimWorld")
		if sw.signals:
			sw.signals.halt_changed.connect(func(_h): play("halt"))
			sw.signals.game_over.connect(func(won, _r): play("victory" if won else "defeat"))
			sw.signals.raid_started.connect(func(_k): play("alarm"))


func _register(sfx_name: String, freq: float, dur: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = make_tone(freq, dur)
	add_child(p)
	_players[sfx_name] = p


## Build a short decaying sine tone as a 16-bit mono AudioStreamWAV.
func make_tone(freq: float, dur: float, rate: int = 22050) -> AudioStreamWAV:
	var count: int = maxi(1, int(rate * dur))
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t: float = float(i) / float(rate)
		var env: float = 1.0 - float(i) / float(count)
		var sample: float = sin(TAU * freq * t) * env * 0.4
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func play(sfx_name: String) -> void:
	if _players.has(sfx_name):
		_players[sfx_name].play()
