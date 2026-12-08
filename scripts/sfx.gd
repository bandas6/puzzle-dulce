extends Node
## Efectos de sonido sintetizados al arrancar (sin archivos).

var _s := {}
var _players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	_s.shoot = _wav([_tone(420, 300, 0.08, 1, 0.22)])
	_s.pop = _wav([_tone(700, 1150, 0.13, 0, 0.3)])
	_s.thud = _wav([_tone(170, 90, 0.12, 1, 0.3)])
	_s.melt = _wav([_tone(1200, 1600, 0.09, 0, 0.18)])
	_s.drop = _wav([_tone(900, 400, 0.18, 0, 0.22)])
	_s.win = _wav([_tone(523, 523, 0.11, 0, 0.25), _tone(659, 659, 0.11, 0, 0.25), _tone(784, 784, 0.11, 0, 0.25), _tone(1046, 1046, 0.3, 0, 0.25)])
	_s.lose = _wav([_tone(320, 110, 0.55, 1, 0.25)])
	_s.coin = _wav([_tone(880, 880, 0.07, 0, 0.22), _tone(1320, 1320, 0.16, 0, 0.22)])
	_s.tap = _wav([_tone(620, 520, 0.04, 0, 0.18)])
	_s.power = _wav([_tone(400, 1400, 0.3, 0, 0.22)])
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(n: String, pitch: float = 1.0) -> void:
	if not Save.data.get("sound", true) or not _s.has(n):
		return
	for p in _players:
		if not p.playing:
			p.stream = _s[n]
			p.pitch_scale = pitch
			p.play()
			return


func _tone(f0: float, f1: float, dur: float, wave: int, vol: float) -> PackedFloat32Array:
	var rate := 22050
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var k := float(i) / n
		ph += TAU * lerpf(f0, f1, k) / rate
		var s := sin(ph) if wave == 0 else 2.0 / PI * asin(sin(ph))
		out[i] = s * (1.0 - k) * (1.0 - k) * minf(1.0, i / 60.0) * vol
	return out


func _wav(parts: Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	for part in parts:
		var o := bytes.size()
		bytes.resize(o + part.size() * 2)
		for i in part.size():
			bytes.encode_s16(o + i * 2, int(clampf(part[i], -1.0, 1.0) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.stereo = false
	w.data = bytes
	return w
