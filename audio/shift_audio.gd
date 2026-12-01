extends Node

const RATE := 22050
const VOICES := 5

var cues: Dictionary = {}
var speakers: Array[AudioStreamPlayer] = []
var next_voice := 0
var muted := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(VOICES):
		var speaker := AudioStreamPlayer.new()
		speaker.volume_db = -7.0
		add_child(speaker)
		speakers.append(speaker)
	# Each note is start time, duration, pitch in Hz and gain. The receipt repeats the dispatch motif.
	cues["start"] = _melody([
		Vector4(0,.14,349.23,.54), Vector4(.085,.16,440,.50), Vector4(.17,.28,523.25,.62)
	], .45)
	cues["pickup"] = _melody([Vector4(0,.10,329.63,.48),Vector4(.05,.16,493.88,.52)], .54)
	cues["throw"] = _movement(true)
	cues["drop"] = _movement(false)
	cues["load"] = _melody([
		Vector4(0,.12,220,.46),Vector4(.045,.18,523.25,.52),Vector4(.135,.26,659.25,.53)
	], .74)
	cues["complete"] = _melody([
		Vector4(0,.22,349.23,.49),Vector4(.13,.22,440,.45),Vector4(.26,.27,523.25,.49),
		Vector4(.43,.21,698.46,.44),Vector4(.63,.50,523.25,.42),Vector4(.63,.50,698.46,.38),Vector4(.63,.54,880,.28)
	], .65)
	cues["pause"] = _melody([Vector4(0,.14,391.99,.36),Vector4(.085,.22,293.66,.38)], .32)
	cues["guide"] = _melody([Vector4(0,.14,587.33,.35),Vector4(.10,.23,880,.37)], .68)


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		for speaker in speakers:
			speaker.stop()


func play_cue(id: String) -> void:
	if muted or speakers.is_empty() or not cues.has(id):
		return
	var speaker := speakers[next_voice]
	next_voice = (next_voice+1) % speakers.size()
	speaker.stream = cues[id]
	speaker.play()


func _melody(notes: Array[Vector4], brightness: float) -> AudioStreamWAV:
	var length := 0.0
	for note in notes:
		length = maxf(length, note.x+note.y)
	var samples := PackedFloat32Array()
	samples.resize(ceili(length * RATE) + 1)
	for note in notes:
		var start := roundi(note.x * RATE)
		var count := mini(roundi(note.y * RATE),samples.size()-start)
		for i in range(count):
			var t := float(i)/RATE
			var life := float(i) / count
			var phase := TAU * note.z * t
			var attack := smoothstep(0,0.006,t)
			var damp := exp(-4.7*life) * minf(1.0,(1.0-life)*22.0)
			var overtones := (sin(2.01*phase)*0.31 + sin(3.98*phase)*0.15) * exp(-8.0*life)
			samples[start+i] += note.w * attack * damp * (sin(phase)+overtones*brightness)
	return _stream(samples)


func _movement(throwing: bool) -> AudioStreamWAV:
	var duration := 0.24 if throwing else 0.16
	var samples := PackedFloat32Array()
	samples.resize(ceili(duration*RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41619
	var low := 0.0
	var phase := 0.0
	for i in range(samples.size()):
		var t := float(i)/RATE
		var life := t/duration
		var noise := rng.randf_range(-1,1)
		if throwing:
			low = lerpf(low, noise, 0.14+0.22*(1-life))
			var lift := sin(PI*life) * sin(PI*life)
			phase += TAU * lerpf(520.0,820.0,life) / RATE
			samples[i] = lift * (low*.72 + sin(phase)*.075)
		else:
			low = lerpf(low,noise,.10)
			phase += TAU * (76.0+95.0*exp(-34.0*t))/RATE
			samples[i] = smoothstep(0,0.002,t) * exp(-7.0*life) * (sin(phase)*.65+low*.36)
	return _stream(samples)


func _stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size()*2)
	for i in range(samples.size()):
		bytes.encode_s16(i*2,roundi(clampf(samples[i],-0.96,0.96)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream
