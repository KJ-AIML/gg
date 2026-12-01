extends Node

const RATE := 22050
const VOICES := 5

var cues: Dictionary = {}
var speakers: Array[AudioStreamPlayer] = []
var floor_speakers: Array[AudioStreamPlayer] = []
var floor_sounds: Dictionary = {}
var next_voice := 0
var next_step := 0
var muted := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(VOICES):
		var speaker := AudioStreamPlayer.new()
		speaker.volume_db = -7.0
		add_child(speaker)
		speakers.append(speaker)
	for i in 3:
		var floor_speaker := AudioStreamPlayer.new()
		add_child(floor_speaker)
		floor_speakers.append(floor_speaker)
	for finish: StringName in [&"stone", &"wood", &"ramp", &"felt"]:
		floor_sounds[finish] = [_contact_sound(finish, false), _contact_sound(finish, true)]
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
		for speaker in floor_speakers:
			speaker.stop()


func play_cue(id: String) -> void:
	if muted or speakers.is_empty() or not cues.has(id):
		return
	var speaker := speakers[next_voice]
	next_voice = (next_voice+1) % speakers.size()
	speaker.stream = cues[id]
	speaker.play()


func play_surface(finish: StringName, strength: float, dropped: bool) -> void:
	if muted or floor_speakers.is_empty():
		return
	var voice := floor_speakers[next_step % floor_speakers.size()]
	var variations := [0.96, 1.043, 0.983, 1.018]
	voice.pitch_scale = variations[next_step % variations.size()]
	next_step += 1
	strength = clampf(strength, 0.0, 1.0)
	voice.volume_db = lerpf(-17.0, -8.5, strength) if dropped else lerpf(-24.0, -14.0, strength)
	voice.stream = floor_sounds[finish][1 if dropped else 0]
	voice.play()


func _contact_sound(finish: StringName, dropped: bool) -> AudioStreamWAV:
	# A sole or crate excites a low thump, a short scuff, and the floor's own resonance.
	var pitches := Vector2(132, 670)
	var ring := 0.12
	var grain := 0.33
	match finish:
		&"wood":
			pitches = Vector2(107, 352)
			ring = 0.27
		&"ramp":
			pitches = Vector2(151, 924)
			ring = 0.32
			grain = 0.42
		&"felt":
			pitches = Vector2(83, 208)
			ring = 0.038
			grain = 0.16
	var duration := 0.25 if dropped else 0.14
	var samples := PackedFloat32Array()
	samples.resize(ceili(duration * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 857 + finish.hash() % 512
	var filtered := 0.0
	var phase := 0.0
	for i in samples.size():
		var t := float(i) / RATE
		var life := t / duration
		var noise := rng.randf_range(-1.0, 1.0)
		filtered = lerpf(filtered, noise, 0.48 if finish == &"ramp" else 0.24)
		phase += TAU * pitches.x * (0.78 + 0.70 * exp(-48.0 * t)) / RATE
		var attack := smoothstep(0.0, 0.0028, t)
		var body := sin(phase) * 0.58 * exp(-7.5 * life)
		var resonance := ring * sin(TAU * pitches.y * t) * exp(-6.2 * life)
		var scuff := filtered * grain * (exp(-16.0 * life) + 0.35 * exp(-5.3 * life))
		samples[i] = attack * (body + resonance + scuff) * minf(1.0, (1.0-life)*18.0)
	return _stream(samples)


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
